<?php
// BROVIAL API integration tests: real HTTP requests against the running server.
//
//   php Backend/tests/api_test.php [base-url]
//   default base-url: http://localhost:8080/OmarApp/Backend/api
//
// Test accounts use apitest+...@example.test and are deleted before and after the run.
// Needs the curl extension and direct DB access (for setup/cleanup only).

declare(strict_types=1);

require dirname(__DIR__) . '/src/autoload.php';

use Brovial\Helpers\Config;
use Brovial\Helpers\Database;
use Brovial\Helpers\Jwt;

$urlArg = array_values(array_filter(array_slice($argv, 1), static fn($a) => strpos($a, '--') !== 0))[0] ?? null;
$BASE = rtrim($urlArg ?? 'http://localhost:8080/OmarApp/Backend/api', '/');
$db = Database::connection();
$passed = 0;
$failed = 0;
$runId = bin2hex(random_bytes(3));

// ------------------------------------------------------------------ helpers

function http(string $method, string $path, $body = null, array $headers = []): array
{
    global $BASE;
    $ch = curl_init($BASE . $path);
    $sendHeaders = $headers;
    if ($body !== null) {
        $sendHeaders[] = 'Content-Type: application/json';
        curl_setopt($ch, CURLOPT_POSTFIELDS, is_string($body) ? $body : json_encode($body, JSON_UNESCAPED_UNICODE));
    }
    curl_setopt_array($ch, [
        CURLOPT_CUSTOMREQUEST  => $method,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HEADER         => true,
        CURLOPT_HTTPHEADER     => $sendHeaders,
        CURLOPT_TIMEOUT        => 20,
    ]);
    $raw = curl_exec($ch);
    if ($raw === false) {
        fwrite(STDERR, "HTTP request failed: " . curl_error($ch) . "\n");
        exit(2);
    }
    $status = curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
    $headerSize = curl_getinfo($ch, CURLINFO_HEADER_SIZE);

    $hdrs = [];
    foreach (explode("\r\n", substr($raw, 0, $headerSize)) as $line) {
        if (strpos($line, ':') !== false) {
            [$k, $v] = explode(':', $line, 2);
            $hdrs[strtolower(trim($k))] = trim($v);
        }
    }
    $text = substr($raw, $headerSize);
    return ['status' => $status, 'headers' => $hdrs, 'json' => json_decode($text, true), 'raw' => $text];
}

/**
 * multipart/form-data upload of $bytes as field $field. $clientMime is what the
 * client claims; the server must ignore it.
 */
function upload(string $path, string $token, string $name, string $bytes, string $clientMime = 'application/octet-stream', string $field = 'file'): array
{
    $tmp = tempnam(sys_get_temp_dir(), 'brv');
    file_put_contents($tmp, $bytes);
    try {
        return uploadFile($path, $token, $tmp, $name, $clientMime, $field);
    } finally {
        @unlink($tmp);
    }
}

function uploadFile(string $path, string $token, string $file, string $name, string $clientMime = 'application/octet-stream', string $field = 'file'): array
{
    global $BASE;
    $ch = curl_init($BASE . $path);
    curl_setopt_array($ch, [
        CURLOPT_POST           => true,
        CURLOPT_POSTFIELDS     => [$field => new CURLFile($file, $clientMime, $name)],
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HEADER         => true,
        CURLOPT_HTTPHEADER     => $token === '' ? [] : ["Authorization: Bearer {$token}"],
        CURLOPT_TIMEOUT        => 120,
    ]);
    $raw = curl_exec($ch);
    $status = curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
    if ($raw === false) {
        return ['status' => 0, 'headers' => [], 'json' => null, 'raw' => 'curl error ' . curl_errno($ch) . ': ' . curl_error($ch)];
    }
    $headerSize = curl_getinfo($ch, CURLINFO_HEADER_SIZE);
    $text = substr((string) $raw, $headerSize);
    return ['status' => $status, 'headers' => [], 'json' => json_decode($text, true), 'raw' => $text];
}

function auth(string $token): array
{
    return ["Authorization: Bearer {$token}"];
}

function check(string $name, bool $ok, string $detail = ''): void
{
    global $passed, $failed;
    if ($ok) {
        $passed++;
        echo "  PASS  {$name}\n";
    } else {
        $failed++;
        echo "  FAIL  {$name}" . ($detail !== '' ? "\n        {$detail}" : '') . "\n";
    }
}

/** Asserts the exact error format {"success":false,"message":"...","code":NNN[,"errors":{}]}. */
function checkError(string $name, array $res, int $status, ?array $errorFields = null): void
{
    $j = $res['json'];
    $keys = is_array($j) ? array_keys($j) : [];
    sort($keys);
    $expectedKeys = $errorFields === null ? ['code', 'message', 'success'] : ['code', 'errors', 'message', 'success'];
    $ok = $res['status'] === $status
        && is_array($j)
        && $j['success'] === false
        && is_string($j['message']) && $j['message'] !== ''
        && $j['code'] === $status
        && $keys === $expectedKeys;
    if ($ok && $errorFields !== null) {
        foreach ($errorFields as $f) {
            $ok = $ok && isset($j['errors'][$f]) && is_string($j['errors'][$f]);
        }
    }
    check($name, $ok, "status={$res['status']} body=" . substr($res['raw'], 0, 300));
}

function email(string $tag): string
{
    global $runId;
    return "apitest+{$tag}-{$runId}@example.test";
}

function cleanup(PDO $db): void
{
    // Uploaded files of test requests (rows cascade, files on disk do not).
    $files = $db->query("SELECT rm.file_path FROM request_media rm
                         JOIN requests r ON r.id = rm.request_id
                         JOIN users u ON u.id = r.customer_id
                         WHERE u.email LIKE 'apitest+%@example.test'")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($files as $relative) {
        $path = \Brovial\Helpers\MediaStorage::absolutePath($relative);
        if (is_file($path)) {
            unlink($path);
        }
        @rmdir(dirname($path)); // only succeeds when the request folder is empty
    }

    // Invoices reference requests with RESTRICT: remove them (and their PDFs) first.
    $pdfs = $db->query("SELECT i.pdf_path FROM invoices i JOIN users u ON u.id = i.customer_id
                        WHERE u.email LIKE 'apitest+%@example.test' AND i.pdf_path IS NOT NULL")->fetchAll(PDO::FETCH_COLUMN);
    foreach ($pdfs as $relative) {
        $path = \Brovial\Models\Invoice::pdfPath($relative);
        if (is_file($path)) {
            unlink($path);
        }
    }
    // Stornorechnungen first: they reference the cancelled invoice (ON DELETE RESTRICT).
    $db->exec("DELETE i FROM invoices i JOIN users u ON u.id = i.customer_id WHERE u.email LIKE 'apitest+%@example.test' AND i.cancels_invoice_id IS NOT NULL");
    $db->exec("DELETE i FROM invoices i JOIN users u ON u.id = i.customer_id WHERE u.email LIKE 'apitest+%@example.test'");
    $db->exec("DELETE n FROM notifications n
               JOIN requests r ON n.type = 'review_created' AND n.title LIKE CONCAT('%', r.request_number, '%')
               JOIN users u ON u.id = r.customer_id
               WHERE u.email LIKE 'apitest+%@example.test'");
    $db->exec("DELETE n FROM notifications n
               JOIN appointments a ON n.link = CONCAT('/admin/termine/', a.id)
               JOIN users u ON u.id = a.customer_id
               WHERE u.email LIKE 'apitest+%@example.test'");
    $db->exec("DELETE n FROM notifications n
               JOIN offers o ON n.link IN (CONCAT('/admin/angebote/', o.id), CONCAT('/angebote/', o.id))
               JOIN requests r ON r.id = o.request_id
               JOIN users u ON u.id = r.customer_id
               WHERE u.email LIKE 'apitest+%@example.test'");
    $db->exec("DELETE n FROM notifications n
               JOIN requests r ON n.link LIKE CONCAT('/admin/anfragen/', r.id, '%')
               JOIN users u ON u.id = r.customer_id
               WHERE u.email LIKE 'apitest+%@example.test'");

    // Requests first (FK RESTRICT on users); answers/services/media/offers/messages cascade.
    $db->exec("DELETE n FROM notifications n
               JOIN requests r ON n.link = CONCAT('/admin/anfragen/', r.id)
               JOIN users u ON u.id = r.customer_id
               WHERE u.email LIKE 'apitest+%@example.test'");
    $db->exec("DELETE r FROM requests r JOIN users u ON u.id = r.customer_id WHERE u.email LIKE 'apitest+%@example.test'");
    // Portfolio test projects: files first, then the rows (photos cascade).
    foreach ($db->query("SELECT i.file_path, i.thumb_path FROM project_images i JOIN projects p ON p.id = i.project_id WHERE p.title LIKE 'APITest%'")->fetchAll() as $img) {
        foreach ([$img['file_path'], $img['thumb_path']] as $rel) {
            try {
                $path = \Brovial\Helpers\MediaStorage::portfolioAbsolutePath($rel);
                if (is_file($path)) {
                    unlink($path);
                }
                @rmdir(dirname($path));
            } catch (Throwable $e) {
            }
        }
    }
    $db->exec("DELETE FROM projects WHERE title LIKE 'APITest%'");
    $db->exec("DELETE FROM services WHERE name LIKE 'APITest %'"); // questions and options cascade
    $db->exec("DELETE FROM employees WHERE email LIKE 'apitest+%@example.test' OR (first_name IN ('Test', 'O''Brien') AND last_name LIKE 'Monteur %')");
    $db->exec("DELETE FROM login_attempts WHERE email LIKE 'apitest+%@example.test'");
    $db->exec("DELETE FROM login_attempts WHERE email = '#guest-request'");
    $db->exec("DELETE FROM users WHERE email LIKE 'apitest+%@example.test'");
}

function register(string $tag, array $extra = []): array
{
    return http('POST', '/auth/register', $extra + [
        'first_name' => 'Test',
        'last_name'  => 'Nutzer',
        'email'      => email($tag),
        'password'   => 'Sicher123',
    ]);
}

cleanup($db);
echo "BROVIAL API tests against {$BASE}\n";

try {
    // ============================================================ services
    echo "\nServices\n";

    $r = http('GET', '/services');
    $services = $r['json']['data']['services'] ?? [];
    check('GET /services returns 200 with success format', $r['status'] === 200 && $r['json']['success'] === true && $r['json']['message'] === 'OK');
    check('GET /services lists the 16 services', count($services) === 16, 'count=' . count($services));
    check('no Malerarbeiten / Streichen in catalog', !preg_grep('/maler|streich/i', array_column($services, 'name')));
    check('services sorted by sort_order', array_column($services, 'sort_order') === array_values((function ($a) { sort($a); return $a; })(array_column($services, 'sort_order'))));
    check('service fields typed (int id, int question_count)', is_int($services[0]['id'] ?? null) && is_int($services[0]['question_count'] ?? null));
    check('UTF-8 names intact', in_array('Spachtelarbeiten Q1–Q4', array_column($services, 'name'), true) && in_array('Türen und Fenster', array_column($services, 'name'), true));

    $r = http('GET', '/services/5');
    check('GET /services/5 returns the service', $r['status'] === 200 && ($r['json']['data']['service']['slug'] ?? '') === 'spachtelarbeiten');

    $allOk = true;
    $detail = '';
    foreach ($services as $s) {
        $r = http('GET', "/services/{$s['id']}/questions");
        $qs = $r['json']['data']['questions'] ?? null;
        if ($r['status'] !== 200 || !is_array($qs) || count($qs) < 4 || count($qs) !== $s['question_count']) {
            $allOk = false;
            $detail = "service {$s['id']}: status {$r['status']}, " . (is_array($qs) ? count($qs) : 'no') . ' questions';
            break;
        }
        foreach ($qs as $q) {
            $isChoice = in_array($q['field_type'], ['single_choice', 'multi_choice'], true);
            $valid = is_bool($q['is_required'])
                && ($isChoice ? count($q['options']) >= 2 : $q['options'] === [])
                && ($q['unit'] === null || ($q['field_type'] === 'number' && in_array($q['unit_label'], ['m²', 'm', 'Stück'], true)));
            if (!$valid) {
                $allOk = false;
                $detail = "question {$q['id']} malformed: " . json_encode($q, JSON_UNESCAPED_UNICODE);
                break 2;
            }
        }
    }
    check('GET /services/{id}/questions: all 16 services, 4+ questions, options/units valid', $allOk, $detail);

    $r = http('GET', '/services/1/questions');
    $units = array_filter(array_column($r['json']['data']['questions'], 'unit_label'));
    check('quantity questions carry unit labels (Elektro: Stück + m)', in_array('Stück', $units, true) && in_array('m', $units, true));

    checkError('GET /services/9999 → 404', http('GET', '/services/9999'), 404);
    checkError('GET /services/9999/questions → 404', http('GET', '/services/9999/questions'), 404);
    checkError('GET /services/abc → 404', http('GET', '/services/abc'), 404);
    checkError('GET /services/0 → 404', http('GET', '/services/0'), 404);
    checkError('GET /services/99999999999 (overflow) → 404', http('GET', '/services/99999999999'), 404);
    checkError('unknown endpoint → 404', http('GET', '/does-not-exist'), 404);
    $r = http('POST', '/services', ['name' => 'x']);
    checkError('POST /services → 405', $r, 405);
    check('405 sends Allow header', ($r['headers']['allow'] ?? '') === 'GET');

    // Inactive service / option are hidden (changed directly in the DB, then restored)
    $db->exec('UPDATE services SET is_active = 0 WHERE id = 16');
    try {
        $r = http('GET', '/services');
        check('inactive service hidden from list', !in_array(16, array_column($r['json']['data']['services'], 'id'), true));
        checkError('inactive service questions → 404', http('GET', '/services/16/questions'), 404);
    } finally {
        $db->exec('UPDATE services SET is_active = 1 WHERE id = 16');
    }
    $optId = (int) $db->query("SELECT o.id FROM question_options o JOIN questions q ON q.id = o.question_id WHERE q.service_id = 2 ORDER BY o.id LIMIT 1")->fetchColumn();
    $db->exec("UPDATE question_options SET is_active = 0 WHERE id = {$optId}");
    try {
        $r = http('GET', '/services/2/questions');
        $ids = [];
        foreach ($r['json']['data']['questions'] as $q) {
            $ids = array_merge($ids, array_column($q['options'], 'id'));
        }
        check('inactive option hidden', !in_array($optId, $ids, true) && $ids !== []);
    } finally {
        $db->exec("UPDATE question_options SET is_active = 1 WHERE id = {$optId}");
    }

    // ============================================================ register
    echo "\nRegistrierung\n";

    $r = register('main', ['phone' => '+49 170 1234567', 'zip' => '10115', 'city' => 'Berlin', 'role' => 'admin']);
    $d = $r['json']['data'] ?? [];
    check('POST /auth/register → 201 with token', $r['status'] === 201 && is_string($d['token'] ?? null) && ($d['token_type'] ?? '') === 'Bearer' && ($d['expires_in'] ?? 0) > 0, substr($r['raw'], 0, 300));
    check('register ignores "role": account is customer', ($d['user']['role'] ?? '') === 'customer');
    check('register never returns password_hash', !array_key_exists('password_hash', $d['user'] ?? ['password_hash' => 1]));
    check('register stores optional fields', ($d['user']['zip'] ?? '') === '10115' && ($d['user']['phone'] ?? '') === '+49 170 1234567');
    $mainToken = $d['token'] ?? '';
    $stored = $db->query("SELECT password_hash FROM users WHERE email = " . $db->quote(email('main')))->fetchColumn();
    check('password stored as bcrypt hash', is_string($stored) && str_starts_with($stored, '$2y$12$') && password_verify('Sicher123', $stored));

    checkError('duplicate email (other case) → 409', register('main', ['email' => strtoupper(email('main'))]), 409, ['email']);
    checkError('empty body → 422 with all required fields', http('POST', '/auth/register', []), 422, ['first_name', 'last_name', 'email', 'password']);
    checkError('invalid email → 422', register('x', ['email' => 'kein-email']), 422, ['email']);
    checkError('password without digit → 422', register('pw1', ['password' => 'nurbuchstaben']), 422, ['password']);
    checkError('password too short → 422', register('pw2', ['password' => 'ab1']), 422, ['password']);
    checkError('password over 72 bytes → 422', register('pw3', ['password' => str_repeat('a1', 37)]), 422, ['password']);
    checkError('invalid zip → 422', register('zip', ['zip' => '1234']), 422, ['zip']);
    checkError('invalid phone → 422', register('tel', ['phone' => 'abc']), 422, ['phone']);
    checkError('first_name too long → 422', register('long', ['first_name' => str_repeat('x', 101)]), 422, ['first_name']);
    checkError('non-string first_name (array) → 422', register('arr', ['first_name' => ['x']]), 422, ['first_name']);
    checkError('non-string first_name (number) → 422', register('num', ['first_name' => 123]), 422, ['first_name']);
    // Leading/trailing control chars are trimmed away; embedded ones are rejected.
    checkError('embedded control character → 422', register('ctl', ['first_name' => "Ma\x00x"]), 422, ['first_name']);
    checkError('embedded tab / newline → 422', register('ctl2', ['city' => "Ber\nlin"]), 422, ['city']);
    checkError('malformed JSON → 400', http('POST', '/auth/register', '{"first_name": '), 400);
    checkError('JSON array instead of object → 400', http('POST', '/auth/register', '[1,2,3]'), 400);

    $evil = "O'Brien\"; DROP TABLE users; --";
    $r = register('sqli', ['last_name' => $evil, 'first_name' => 'Jürgen-Ömer']);
    check('quotes / SQL in input stored literally', $r['status'] === 201 && ($r['json']['data']['user']['last_name'] ?? '') === $evil && ($r['json']['data']['user']['first_name'] ?? '') === 'Jürgen-Ömer');
    check('users table still exists', (int) $db->query('SELECT COUNT(*) FROM users')->fetchColumn() > 0);

    // ============================================================ login / me
    echo "\nLogin und /me\n";

    $r = http('POST', '/auth/login', ['email' => '  ' . strtoupper(email('main')) . ' ', 'password' => 'Sicher123']);
    check('login (email case/spaces normalised) → 200 with token', $r['status'] === 200 && is_string($r['json']['data']['token'] ?? null) && ($r['json']['data']['user']['email'] ?? '') === email('main'));
    $token = $r['json']['data']['token'] ?? '';
    check('login sets last_login_at', $db->query("SELECT last_login_at IS NOT NULL FROM users WHERE email = " . $db->quote(email('main')))->fetchColumn() == 1);

    $wrongPw = http('POST', '/auth/login', ['email' => email('main'), 'password' => 'Falsch123']);
    $unknown = http('POST', '/auth/login', ['email' => email('nobody'), 'password' => 'Falsch123']);
    checkError('wrong password → 401', $wrongPw, 401);
    checkError('unknown email → 401', $unknown, 401);
    check('wrong password and unknown email give the same message', ($wrongPw['json']['message'] ?? 1) === ($unknown['json']['message'] ?? 2));
    checkError('login without password → 422', http('POST', '/auth/login', ['email' => email('main')]), 422, ['password']);
    checkError('GET /auth/login → 405', http('GET', '/auth/login'), 405);

    $r = http('POST', '/auth/login', ['email' => 'admin@brovial.de', 'password' => 'Admin!2026']);
    check('demo admin can log in with role admin', $r['status'] === 200 && ($r['json']['data']['user']['role'] ?? '') === 'admin');

    $r = http('GET', '/auth/me', null, auth($token));
    check('GET /auth/me with token → 200 user', $r['status'] === 200 && ($r['json']['data']['user']['email'] ?? '') === email('main') && !isset($r['json']['data']['user']['password_hash']));

    $r = http('GET', '/auth/me');
    checkError('GET /auth/me without token → 401', $r, 401);
    check('401 sends WWW-Authenticate: Bearer', ($r['headers']['www-authenticate'] ?? '') === 'Bearer');
    checkError('malformed Authorization header → 401', http('GET', '/auth/me', null, ['Authorization: Bearer nicht-gueltig']), 401);

    [$h, $p, $s] = explode('.', $token);
    $claims = json_decode(base64_decode(strtr($p, '-_', '+/')), true);
    $claims['role'] = 'admin';
    $forgedPayload = rtrim(strtr(base64_encode(json_encode($claims)), '+/', '-_'), '=');
    checkError('tampered payload (role=admin) → 401', http('GET', '/auth/me', null, auth("{$h}.{$forgedPayload}.{$s}")), 401);

    $noneHeader = rtrim(strtr(base64_encode('{"alg":"none","typ":"JWT"}'), '+/', '-_'), '=');
    checkError('alg=none token → 401', http('GET', '/auth/me', null, auth("{$noneHeader}.{$p}.{$s}")), 401);

    $secret = (string) Config::get('jwt.secret');
    $iss = (string) Config::get('jwt.issuer');
    $expired = Jwt::encode(['iss' => $iss, 'sub' => $claims['sub'], 'role' => 'customer', 'iat' => time() - 7200, 'exp' => time() - 3600], $secret);
    checkError('expired token → 401', http('GET', '/auth/me', null, auth($expired)), 401);
    $wrongIss = Jwt::encode(['iss' => 'someone-else', 'sub' => $claims['sub'], 'iat' => time(), 'exp' => time() + 600], $secret);
    checkError('wrong issuer → 401', http('GET', '/auth/me', null, auth($wrongIss)), 401);
    $otherKey = Jwt::encode(['iss' => $iss, 'sub' => $claims['sub'], 'iat' => time(), 'exp' => time() + 600], str_repeat('k', 32));
    checkError('token signed with another key → 401', http('GET', '/auth/me', null, auth($otherKey)), 401);
    $ghost = Jwt::encode(['iss' => $iss, 'sub' => '999999', 'iat' => time(), 'exp' => time() + 600], $secret);
    checkError('valid token for non-existent user → 401', http('GET', '/auth/me', null, auth($ghost)), 401);

    // Deactivated account: existing token stops working, login gives 403
    $r = register('inactive');
    $inactiveToken = $r['json']['data']['token'] ?? '';
    $db->exec("UPDATE users SET is_active = 0 WHERE email = " . $db->quote(email('inactive')));
    checkError('token of deactivated user → 401', http('GET', '/auth/me', null, auth($inactiveToken)), 401);
    checkError('login to deactivated account → 403', http('POST', '/auth/login', ['email' => email('inactive'), 'password' => 'Sicher123']), 403);

    // ============================================================ rate limiting
    echo "\nRate Limiting\n";

    register('locked');
    $statuses = [];
    for ($i = 0; $i < 5; $i++) {
        $statuses[] = http('POST', '/auth/login', ['email' => email('locked'), 'password' => 'Falsch123'])['status'];
    }
    check('5 wrong passwords → 401 each', $statuses === [401, 401, 401, 401, 401], implode(',', $statuses));
    $r = http('POST', '/auth/login', ['email' => email('locked'), 'password' => 'Sicher123']);
    checkError('6th attempt (even correct password) → 429', $r, 429);
    $retry = (int) ($r['headers']['retry-after'] ?? 0);
    check('429 sends Retry-After within the 15-minute window', $retry >= 1 && $retry <= 900, "Retry-After={$retry}");
    $before = (int) $db->query("SELECT COUNT(*) FROM login_attempts WHERE email = " . $db->quote(email('locked')))->fetchColumn();
    http('POST', '/auth/login', ['email' => email('locked'), 'password' => 'Falsch123']);
    $after = (int) $db->query("SELECT COUNT(*) FROM login_attempts WHERE email = " . $db->quote(email('locked')))->fetchColumn();
    check('attempts while locked are not recorded (lock cannot be extended)', $before === 5 && $after === 5, "before={$before} after={$after}");
    $r = http('POST', '/auth/login', ['email' => email('main'), 'password' => 'Sicher123']);
    check('other accounts from the same IP are not locked', $r['status'] === 200);

    $db->exec("UPDATE login_attempts SET created_at = NOW() - INTERVAL 16 MINUTE WHERE email = " . $db->quote(email('locked')));
    $r = http('POST', '/auth/login', ['email' => email('locked'), 'password' => 'Sicher123']);
    check('lock lifts after the 15-minute window', $r['status'] === 200);

    $seq = [];
    foreach (['Falsch1', 'Falsch2', 'Falsch3', 'Falsch4', 'Sicher123', 'Falsch5', 'Falsch6', 'Falsch7', 'Falsch8'] as $pw) {
        $seq[] = http('POST', '/auth/login', ['email' => email('locked'), 'password' => $pw])['status'];
    }
    check('successful login resets the counter', $seq === [401, 401, 401, 401, 200, 401, 401, 401, 401], implode(',', $seq));

    register('spray');
    $ins = $db->prepare('INSERT INTO login_attempts (email, ip_address) VALUES (?, ?)');
    for ($i = 1; $i <= 20; $i++) {
        $ins->execute([email('spray'), "203.0.113.{$i}"]);
    }
    checkError('20 failures from other IPs lock the email everywhere → 429', http('POST', '/auth/login', ['email' => email('spray'), 'password' => 'Sicher123']), 429);

    // ============================================================ requests
    echo "\nAnfragen\n";

    $customerToken = register('req1', ['street' => 'Teststraße 1', 'zip' => '10115', 'city' => 'Berlin'])['json']['data']['token'] ?? '';
    $otherToken = register('req2')['json']['data']['token'] ?? '';
    $adminToken = http('POST', '/auth/login', ['email' => 'admin@brovial.de', 'password' => 'Admin!2026'])['json']['data']['token'] ?? '';
    $employeeToken = http('POST', '/auth/login', ['email' => 'mitarbeiter@brovial.de', 'password' => 'Mitarbeiter!2026'])['json']['data']['token'] ?? '';

    /** Questions of a service from the public API, keyed by id. */
    $questionsOf = static function (int $serviceId): array {
        $qs = [];
        foreach (http('GET', "/services/{$serviceId}/questions")['json']['data']['questions'] as $q) {
            $qs[$q['id']] = $q;
        }
        return $qs;
    };
    /** A valid answer for every question of a service. */
    $answerAll = static function (array $questions): array {
        $answers = [];
        foreach ($questions as $q) {
            $optionIds = array_column($q['options'], 'id');
            switch ($q['field_type']) {
                case 'single_choice': $answers[] = ['question_id' => $q['id'], 'option_ids' => [$optionIds[0]]]; break;
                case 'multi_choice':  $answers[] = ['question_id' => $q['id'], 'option_ids' => array_slice($optionIds, 0, 2)]; break;
                case 'number':        $answers[] = ['question_id' => $q['id'], 'value' => 24.5]; break;
                case 'text':          $answers[] = ['question_id' => $q['id'], 'value' => 'Testtext']; break;
                case 'textarea':      $answers[] = ['question_id' => $q['id'], 'value' => "Zeile 1\nZeile 2"]; break;
                case 'boolean':       $answers[] = ['question_id' => $q['id'], 'value' => true]; break;
                case 'date':          $answers[] = ['question_id' => $q['id'], 'value' => '2027-01-15']; break;
            }
        }
        return $answers;
    };
    $firstOfType = static function (array $questions, string $type): ?array {
        foreach ($questions as $q) {
            if ($q['field_type'] === $type) {
                return $q;
            }
        }
        return null;
    };

    $q5 = $questionsOf(5);   // Spachtelarbeiten: single_choice, number m², multi_choice, …
    $q6 = $questionsOf(6);   // Trockenbau
    $q9 = $questionsOf(9);   // Abbrucharbeiten: has a text question
    $q16 = $questionsOf(16); // Komplettsanierung: has textarea + date
    $base = [
        'street' => 'Musterweg 5', 'zip' => '10437', 'city' => 'Berlin',
        'description' => "Altbau, 3. OG.\nBitte vorher anrufen.",
        'preferred_date' => date('Y-m-d', strtotime('+14 days')),
    ];
    $payload = $base + ['services' => [
        ['service_id' => 5, 'note' => 'Wohnzimmer', 'answers' => $answerAll($q5)],
        ['service_id' => 6, 'answers' => $answerAll($q6)],
    ]];
    $countRequests = static fn() => (int) $db->query('SELECT COUNT(*) FROM requests')->fetchColumn();

    checkError('POST /requests without token → 401', http('POST', '/requests', $payload), 401);
    checkError('GET /requests without token → 401', http('GET', '/requests'), 401);
    checkError('GET /requests/1 without token → 401', http('GET', '/requests/1'), 401);
    checkError('admin cannot create customer requests → 403', http('POST', '/requests', $payload, auth($adminToken)), 403);
    checkError('employee cannot list customer requests → 403', http('GET', '/requests', null, auth($employeeToken)), 403);

    $r = http('POST', '/requests', $payload, auth($customerToken));
    $created = $r['json']['data']['request'] ?? [];
    $sentAnswers = count($answerAll($q5)) + count($answerAll($q6));
    check('POST /requests (2 services, all field types) → 201', $r['status'] === 201 && ($r['json']['message'] ?? '') === 'Anfrage erfolgreich gesendet.', substr($r['raw'], 0, 400));
    check('request number BR-YYYY-NNNNNN, status neu', (bool) preg_match('/^BR-\d{4}-\d{6}$/', $created['request_number'] ?? '') && ($created['status'] ?? '') === 'neu');
    check('title generated from the service names', ($created['title'] ?? '') === 'Spachtelarbeiten Q1–Q4, Trockenbau');
    check('address, date and multi-line description stored', ($created['zip'] ?? '') === '10437' && ($created['preferred_date'] ?? '') === $base['preferred_date'] && ($created['description'] ?? '') === $base['description']);
    $svc = $created['services'] ?? [];
    check('both services stored in catalog order, with note', array_column($svc, 'id') === [5, 6] && ($svc[0]['note'] ?? '') === 'Wohnzimmer');
    $returned = array_merge($svc[0]['answers'] ?? [], $svc[1]['answers'] ?? []);
    check('every answer stored once', count($returned) === $sentAnswers, 'returned ' . count($returned) . " of {$sentAnswers}");
    $byType = [];
    foreach ($returned as $a) {
        $byType[$a['field_type']][] = $a;
    }
    check('number answer typed, with unit label', ($byType['number'][0]['value'] ?? null) === 24.5 && in_array($byType['number'][0]['unit_label'] ?? '', ['m²', 'm', 'Stück'], true));
    check('boolean answer typed', ($byType['boolean'][0]['value'] ?? null) === true);
    check('single choice returns its option label', count($byType['single_choice'][0]['options'] ?? []) === 1 && is_string($byType['single_choice'][0]['options'][0]['label'] ?? null));
    check('multi choice returns 2 options', count($byType['multi_choice'][0]['options'] ?? []) === 2);
    check('media list present (upload comes later)', ($created['media'] ?? null) === []);
    $newId = (int) ($created['id'] ?? 0);
    check('admins notified about the new request', (int) $db->query("SELECT COUNT(*) FROM notifications WHERE link = '/admin/anfragen/{$newId}' AND type = 'request_created'")->fetchColumn() >= 1);

    // ------------------------------------------------ requests without an account
    echo "\nAnfragen ohne Konto\n";
    $db->exec("DELETE FROM login_attempts WHERE email = '#guest-request'");
    $contact = ['first_name' => 'Gast', 'last_name' => 'Kunde', 'email' => email('guest'), 'phone' => '+49 170 5550000'];
    checkError('guest request: contact and request errors come together → 422', http('POST', '/requests/guest', ['services' => []]), 422, ['first_name', 'last_name', 'email', 'phone', 'street', 'zip', 'city', 'services']);
    checkError('guest request: invalid phone → 422', http('POST', '/requests/guest', ['phone' => 'abc'] + $contact + $payload), 422, ['phone']);
    $before = $countRequests();
    $r = http('POST', '/requests/guest', $contact + $payload);
    $g = $r['json']['data'] ?? [];
    $guestRequestId = (int) ($g['request']['id'] ?? 0);
    check('POST /requests/guest without login → 201 with the request', $r['status'] === 201 && $countRequests() === $before + 1 && (bool) preg_match('/^BR-\d{4}-\d{6}$/', $g['request']['request_number'] ?? ''), substr($r['raw'], 0, 400));
    check('…returns a claim token and a short-lived upload token', strlen($g['claim_token'] ?? '') === 64 && is_string($g['token'] ?? null) && ($g['expires_in'] ?? 0) > 0 && ($g['expires_in'] ?? 99999) <= 7200);
    $guestRow = $db->query("SELECT * FROM users WHERE email = " . $db->quote($contact['email']))->fetch();
    check('guest stored as customer, is_guest = 1, only the hash of the claim token', ($guestRow['role'] ?? '') === 'customer' && (int) ($guestRow['is_guest'] ?? 0) === 1
        && ($guestRow['guest_claim_hash'] ?? '') === hash('sha256', $g['claim_token'] ?? '') && ($guestRow['phone'] ?? '') === '+49 170 5550000' && ($guestRow['zip'] ?? '') === '10437');
    checkError('a guest cannot log in (no usable password)', http('POST', '/auth/login', ['email' => $contact['email'], 'password' => 'Sicher123']), 401);
    check('admins notified about the guest request', (int) $db->query("SELECT COUNT(*) FROM notifications WHERE link = '/admin/anfragen/{$guestRequestId}' AND type = 'request_created'")->fetchColumn() >= 1);
    $r = http('GET', "/admin/requests/{$guestRequestId}", null, auth($adminToken));
    check('admin sees the guest request with contact data, marked as without account', $r['status'] === 200 && ($r['json']['data']['request']['customer']['is_guest'] ?? null) === true && ($r['json']['data']['request']['customer']['phone'] ?? '') === '+49 170 5550000');
    $r = http('GET', '/admin/requests', null, auth($adminToken));
    $listed = array_values(array_filter($r['json']['data']['requests'] ?? [], static fn($x) => ($x['id'] ?? 0) === $guestRequestId));
    check('admin list marks the guest request', ($listed[0]['customer_is_guest'] ?? null) === true);
    check('guest token opens the own request (for photo uploads)', http('GET', "/requests/{$guestRequestId}", null, auth($g['token'] ?? ''))['status'] === 200);
    checkError('guest token cannot open someone else\'s request → 404', http('GET', "/requests/{$newId}", null, auth($g['token'] ?? '')), 404);

    $r = http('POST', '/requests/guest', ['first_name' => 'Anders'] + $contact + $payload);
    $g2 = $r['json']['data'] ?? [];
    $guestCount = (int) $db->query("SELECT COUNT(*) FROM users WHERE email = " . $db->quote($contact['email']))->fetchColumn();
    check('second guest request with the same email → same guest, new claim token', $r['status'] === 201 && $guestCount === 1 && ($g2['claim_token'] ?? '') !== ($g['claim_token'] ?? ''));
    checkError('guest request with a registered email → 409 (please log in)', http('POST', '/requests/guest', ['email' => email('req1')] + $contact + $payload), 409, ['email']);

    checkError('register with a guest\'s email but no claim token → 409', register('guest'), 409, ['email']);
    checkError('register with an outdated claim token → 409', register('guest', ['guest_claim_token' => $g['claim_token'] ?? '']), 409, ['email']);
    $r = register('guest', ['guest_claim_token' => $g2['claim_token'] ?? '', 'first_name' => 'Gabi']);
    $acc = $r['json']['data'] ?? [];
    check('register with the claim token → 201, same account, no longer a guest', $r['status'] === 201 && ($acc['user']['id'] ?? 0) === (int) ($guestRow['id'] ?? -1) && ($acc['user']['is_guest'] ?? null) === false && ($acc['user']['first_name'] ?? '') === 'Gabi', substr($r['raw'], 0, 300));
    $r = http('GET', '/requests', null, auth($acc['token'] ?? ''));
    check('both guest requests now belong to the account', ($r['json']['data']['meta']['total'] ?? 0) === 2);
    check('the account logs in with its new password', http('POST', '/auth/login', ['email' => $contact['email'], 'password' => 'Sicher123'])['status'] === 200);
    check('the claim token is used up', $db->query("SELECT guest_claim_hash FROM users WHERE email = " . $db->quote($contact['email']))->fetchColumn() === null);
    checkError('a guest request with the now registered email → 409', http('POST', '/requests/guest', $contact + $payload), 409, ['email']);

    $db->exec("DELETE FROM login_attempts WHERE email = '#guest-request'");
    $ins = $db->prepare("INSERT INTO login_attempts (email, ip_address) VALUES ('#guest-request', ?)");
    foreach (['127.0.0.1', '::1'] as $ip) {
        for ($i = 0; $i < 5; $i++) {
            $ins->execute([$ip]);
        }
    }
    $before = $countRequests();
    $r = http('POST', '/requests/guest', ['email' => email('guest-limit')] + $contact + $payload);
    checkError('6th guest request from one address within an hour → 429', $r, 429);
    check('…with Retry-After and nothing stored', isset($r['headers']['retry-after']) && $countRequests() === $before);
    $db->exec("DELETE FROM login_attempts WHERE email = '#guest-request'");

    $r = http('POST', '/requests', $base + ['title' => 'Mein Projekt', 'services' => [
        ['service_id' => 16, 'answers' => $answerAll($q16)],
        ['service_id' => 9, 'answers' => $answerAll($q9)],
    ]], auth($customerToken));
    $types = [];
    foreach ($r['json']['data']['request']['services'] ?? [] as $s) {
        foreach ($s['answers'] as $a) {
            $types[$a['field_type']] = $a['value'];
        }
    }
    check('text, textarea and date answers round-trip', $r['status'] === 201 && ($types['text'] ?? '') === 'Testtext' && ($types['textarea'] ?? '') === "Zeile 1\nZeile 2" && ($types['date'] ?? '') === '2027-01-15', substr($r['raw'], 0, 300));
    check('custom title kept', ($r['json']['data']['request']['title'] ?? '') === 'Mein Projekt');

    $required5 = array_values(array_filter($q5, static fn($q) => $q['is_required']));
    $minimal = array_values(array_filter($answerAll($q5), static fn($a) => $q5[$a['question_id']]['is_required']));
    $optionalEmpty = array_map(static fn($q) => in_array($q['field_type'], ['single_choice', 'multi_choice'], true)
        ? ['question_id' => $q['id'], 'option_ids' => []]
        : ['question_id' => $q['id'], 'value' => null], array_filter($q5, static fn($q) => !$q['is_required']));
    $r = http('POST', '/requests', $base + ['services' => [['service_id' => 5, 'answers' => array_merge($minimal, array_values($optionalEmpty))]]], auth($customerToken));
    check('only required answers (+ empty optional ones) → 201', $r['status'] === 201, substr($r['raw'], 0, 300));

    // List and detail
    $r = http('GET', '/requests', null, auth($customerToken));
    $list = $r['json']['data']['requests'] ?? [];
    check('GET /requests lists own requests, newest first', $r['status'] === 200 && count($list) === 3 && ($r['json']['data']['meta']['total'] ?? 0) === 3 && $list[2]['id'] === $newId);
    check('list items carry services', array_column($list[2]['services'] ?? [], 'name') === ['Spachtelarbeiten Q1–Q4', 'Trockenbau']);
    $r = http('GET', '/requests?per_page=1&page=2', null, auth($customerToken));
    check('pagination (per_page=1, page=2)', count($r['json']['data']['requests'] ?? []) === 1 && ($r['json']['data']['meta']['total_pages'] ?? 0) === 3);
    checkError('per_page=51 → 422', http('GET', '/requests?per_page=51', null, auth($customerToken)), 422, ['per_page']);
    checkError('page=abc → 422', http('GET', '/requests?page=abc', null, auth($customerToken)), 422, ['page']);

    $r = http('GET', "/requests/{$newId}", null, auth($customerToken));
    check('GET /requests/{id} returns the full request', $r['status'] === 200 && ($r['json']['data']['request']['request_number'] ?? '') === $created['request_number'] && count($r['json']['data']['request']['services'] ?? []) === 2);
    checkError("other customer: GET /requests/{id} → 404", http('GET', "/requests/{$newId}", null, auth($otherToken)), 404);
    check('other customer: list is empty', (http('GET', '/requests', null, auth($otherToken))['json']['data']['meta']['total'] ?? -1) === 0);
    checkError('GET /requests/999999 → 404', http('GET', '/requests/999999', null, auth($customerToken)), 404);

    // Validation (nothing may be stored on 422)
    $before = $countRequests();
    $post = static fn(array $body) => http('POST', '/requests', $body, auth($customerToken));
    $with5 = static fn(array $answers) => $base + ['services' => [['service_id' => 5, 'answers' => $answers]]];
    $answers5 = $answerAll($q5);
    $replace = static function (array $answers, int $qid, array $new): array {
        foreach ($answers as &$a) {
            if ($a['question_id'] === $qid) {
                $a = ['question_id' => $qid] + $new;
            }
        }
        return $answers;
    };
    $single = $firstOfType($q5, 'single_choice');
    $number = $firstOfType($q5, 'number');
    $boolean = $firstOfType($q5, 'boolean');
    $multi = $firstOfType($q5, 'multi_choice');
    $k = static fn(int $sid, int $qid) => "service.{$sid}.question.{$qid}";

    checkError('missing required answer → 422 on that question', $post($with5(array_values(array_filter($answers5, static fn($a) => $a['question_id'] !== $required5[0]['id'])))), 422, [$k(5, $required5[0]['id'])]);
    checkError('no services → 422', $post($base + ['services' => []]), 422, ['services']);
    checkError('services as object → 422', $post($base + ['services' => ['a' => ['service_id' => 5]]]), 422, ['services']);
    checkError('service_id as string → 422', $post($base + ['services' => [['service_id' => '5']]]), 422, ['services.0']);
    checkError('unknown service → 422', $post($base + ['services' => [['service_id' => 999, 'answers' => []]]]), 422, ['service.999']);
    checkError('duplicate service → 422', $post($base + ['services' => [['service_id' => 5, 'answers' => $answers5], ['service_id' => 5, 'answers' => $answers5]]]), 422, ['service.5']);
    $db->exec('UPDATE services SET is_active = 0 WHERE id = 16');
    try {
        checkError('inactive service → 422', $post($base + ['services' => [['service_id' => 16, 'answers' => $answerAll($q16)]]]), 422, ['service.16']);
    } finally {
        $db->exec('UPDATE services SET is_active = 1 WHERE id = 16');
    }
    $foreignQ = array_key_first($q6);
    checkError("question of another service → 422", $post($with5(array_merge($answers5, [['question_id' => $foreignQ, 'value' => 1]]))), 422, [$k(5, $foreignQ)]);
    checkError('same question answered twice → 422', $post($with5(array_merge($answers5, [['question_id' => $number['id'], 'value' => 3]]))), 422, [$k(5, $number['id'])]);
    checkError('answers as object → 422', $post($base + ['services' => [['service_id' => 5, 'answers' => ['x' => 1]]]]), 422, ['service.5.answers']);
    $twoOptions = array_slice(array_column($single['options'], 'id'), 0, 2);
    checkError('single choice with 2 options → 422', $post($with5($replace($answers5, $single['id'], ['option_ids' => $twoOptions]))), 422, [$k(5, $single['id'])]);
    checkError('option of another question → 422', $post($with5($replace($answers5, $single['id'], ['option_ids' => [$multi['options'][0]['id']]]))), 422, [$k(5, $single['id'])]);
    checkError('option id as string → 422', $post($with5($replace($answers5, $single['id'], ['option_ids' => [(string) $single['options'][0]['id']]]))), 422, [$k(5, $single['id'])]);
    checkError('number as string → 422', $post($with5($replace($answers5, $number['id'], ['value' => '24']))), 422, [$k(5, $number['id'])]);
    checkError('number below min (-1) → 422', $post($with5($replace($answers5, $number['id'], ['value' => -1]))), 422, [$k(5, $number['id'])]);
    checkError('number above DECIMAL range → 422', $post($with5($replace($answers5, $number['id'], ['value' => 1e12]))), 422, [$k(5, $number['id'])]);
    checkError('boolean as "ja" → 422', $post($with5($replace($answers5, $boolean['id'], ['value' => 'ja']))), 422, [$k(5, $boolean['id'])]);
    $text = $firstOfType($q9, 'text');
    $a9 = $answerAll($q9);
    checkError('text over 255 characters → 422', $post($base + ['services' => [['service_id' => 9, 'answers' => $replace($a9, $text['id'], ['value' => str_repeat('x', 256)])]]]), 422, [$k(9, $text['id'])]);
    checkError('line break in single-line text → 422', $post($base + ['services' => [['service_id' => 9, 'answers' => $replace($a9, $text['id'], ['value' => "a\nb"])]]]), 422, [$k(9, $text['id'])]);
    $textarea = $firstOfType($q16, 'textarea');
    $dateQ = $firstOfType($q16, 'date');
    $a16 = $answerAll($q16);
    checkError('textarea over 5000 characters → 422', $post($base + ['services' => [['service_id' => 16, 'answers' => $replace($a16, $textarea['id'], ['value' => str_repeat('x', 5001)])]]]), 422, [$k(16, $textarea['id'])]);
    checkError('impossible date 2027-02-30 → 422', $post($base + ['services' => [['service_id' => 16, 'answers' => $replace($a16, $dateQ['id'], ['value' => '2027-02-30'])]]]), 422, [$k(16, $dateQ['id'])]);
    checkError('preferred_date in the past → 422', $post(['preferred_date' => '2020-01-01'] + $with5($answers5)), 422, ['preferred_date']);
    checkError('missing address → 422', $post(['services' => [['service_id' => 5, 'answers' => $answers5]]]), 422, ['street', 'zip', 'city']);
    checkError('invalid zip → 422', $post(['zip' => '1234'] + $with5($answers5)), 422, ['zip']);
    checkError('malformed JSON → 400', http('POST', '/requests', '{"services": [', auth($customerToken)), 400);
    check('nothing stored by rejected requests', $countRequests() === $before, 'before=' . $before . ' after=' . $countRequests());

    // ============================================================ media upload
    echo "\nMedien (Upload und Abruf)\n";

    $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
    $jpg = base64_decode('/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////////////////////////////////////////////////////////wgALCAABAAEBAREA/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA=');
    $webp = base64_decode('UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==');
    $mp4 = pack('N', 24) . 'ftypisom' . pack('N', 512) . 'isomiso2' . pack('N', 8) . 'free';
    $mov = pack('N', 20) . 'ftypqt  ' . pack('N', 0) . 'qt  ' . pack('N', 8) . 'free';
    $mediaPath = "/requests/{$newId}/media";

    checkError('upload without token → 401', upload($mediaPath, '', 'a.png', $png), 401);
    checkError('admin cannot upload → 403', upload($mediaPath, $adminToken, 'a.png', $png), 403);
    checkError("other customer's request → 404", upload($mediaPath, $otherToken, 'a.png', $png), 404);
    checkError('unknown request → 404', upload('/requests/999999/media', $customerToken, 'a.png', $png), 404);

    $uploaded = [];
    foreach ([['wand.png', $png, 'image/png'], ['decke.jpg', $jpg, 'image/jpeg'], ['boden.webp', $webp, 'image/webp'],
              ['rundgang.mp4', $mp4, 'video/mp4'], ['clip.MOV', $mov, 'video/quicktime']] as [$name, $bytes, $expectMime]) {
        $r = upload($mediaPath, $customerToken, $name, $bytes, 'application/octet-stream');
        $m = $r['json']['data']['media'] ?? [];
        // Photos are re-encoded (metadata removed), so only videos keep their exact size.
        $sizeOk = $expectMime[0] === 'v' ? ($m['size_bytes'] ?? 0) === strlen($bytes) : ($m['size_bytes'] ?? 0) > 0;
        check("upload {$name} → 201 as {$expectMime}", $r['status'] === 201 && ($m['mime_type'] ?? '') === $expectMime && $sizeOk, substr($r['raw'], 0, 300));
        $uploaded[$name] = $m;
    }
    check('media_type image / video', ($uploaded['wand.png']['media_type'] ?? '') === 'image' && ($uploaded['clip.MOV']['media_type'] ?? '') === 'video');
    check('response has url, never the storage path', ($uploaded['wand.png']['url'] ?? '') === "/requests/{$newId}/media/{$uploaded['wand.png']['id']}" && !isset($uploaded['wand.png']['file_path']));

    $rows = $db->query("SELECT file_path, original_name FROM request_media WHERE request_id = {$newId} ORDER BY id")->fetchAll();
    $randomNames = true;
    foreach ($rows as $row) {
        $randomNames = $randomNames
            && preg_match('#^r' . $newId . '/[a-f0-9]{32}\.(jpg|png|webp|mp4|mov)$#', $row['file_path'])
            && stripos($row['file_path'], pathinfo($row['original_name'], PATHINFO_FILENAME)) === false;
    }
    check('stored under random names, never the original name', $randomNames && count($rows) === 5);
    $storageRoot = realpath((string) Config::get('uploads.path'));
    $firstFile = \Brovial\Helpers\MediaStorage::absolutePath($rows[0]['file_path']);
    $storedInfo = @getimagesize($firstFile);
    check('stored photo is a valid re-encoded PNG (1×1)', is_file($firstFile) && $storedInfo !== false && $storedInfo['mime'] === 'image/png' && $storedInfo[0] === 1 && $storedInfo[1] === 1);
    check('storage is outside the web root', $storageRoot !== false && stripos($storageRoot, realpath('C:/xampp/htdocs')) !== 0, (string) $storageRoot);
    check('storage has a deny-all .htaccess (defense in depth)', is_file($storageRoot . '/.htaccess') && strpos((string) file_get_contents($storageRoot . '/.htaccess'), 'php_flag engine off') !== false);

    // Rejected uploads (real content decides, not name or Content-Type)
    $countMedia = static fn() => (int) $db->query("SELECT COUNT(*) FROM request_media WHERE request_id = {$newId}")->fetchColumn();
    $beforeRejects = $countMedia();
    checkError('PHP script renamed to .jpg (sent as image/jpeg) → 415', upload($mediaPath, $customerToken, 'foto.jpg', "<?php phpinfo(); ?>\n", 'image/jpeg'), 415);
    checkError('JPEG header followed by PHP code → 415', upload($mediaPath, $customerToken, 'foto.jpg', "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00<?php phpinfo(); ?>", 'image/jpeg'), 415);
    checkError('real GIF named .jpg → 415', upload($mediaPath, $customerToken, 'bild.jpg', base64_decode('R0lGODlhAQABAAAAACw='), 'image/jpeg'), 415);
    checkError('SVG named .png → 415', upload($mediaPath, $customerToken, 'logo.png', '<svg xmlns="http://www.w3.org/2000/svg"/>', 'image/png'), 415);
    checkError('HTML named .mp4 → 415', upload($mediaPath, $customerToken, 'video.mp4', '<html><script>alert(1)</script></html>', 'video/mp4'), 415);
    checkError('.php extension with real PNG content → 415', upload($mediaPath, $customerToken, 'shell.php', $png, 'image/png'), 415);
    checkError('.gif extension → 415', upload($mediaPath, $customerToken, 'a.gif', $png), 415);
    checkError('PNG content named .mp4 (extension/content mismatch) → 415', upload($mediaPath, $customerToken, 'clip.mp4', $png), 415);
    checkError('empty file → 422', upload($mediaPath, $customerToken, 'leer.jpg', ''), 422, ['file']);
    checkError('missing "file" field → 422', upload($mediaPath, $customerToken, 'a.png', $png, 'image/png', 'datei'), 422, ['file']);
    checkError('JSON instead of multipart → 415', http('POST', $mediaPath, ['file' => 'x'], auth($customerToken)), 415);
    $bigImage = $png . str_repeat("\0", 10 * 1024 * 1024 + 1 - strlen($png));
    $r = upload($mediaPath, $customerToken, 'gross.png', $bigImage, 'image/png');
    checkError('image over 10 MB → 413', $r, 413);
    check('413 message is German and names the limit', strpos($r['json']['message'] ?? '', '10 MB') !== false, $r['json']['message'] ?? '');
    if (in_array('--skip-large-upload', $argv, true)) {
        // PHP's single-threaded built-in server on Windows can hang on a 100 MB body.
        echo "  SKIP  video over 100 MB → 413 (--skip-large-upload; run against Apache)\n";
    } else {
        $bigVideoFile = tempnam(sys_get_temp_dir(), 'brv');
        $fh = fopen($bigVideoFile, 'wb');
        fwrite($fh, $mp4);
        ftruncate($fh, 100 * 1024 * 1024 + 1);
        fclose($fh);
        try {
            checkError('video over 100 MB → 413', uploadFile($mediaPath, $customerToken, $bigVideoFile, 'lang.mp4', 'video/mp4'), 413);
        } finally {
            unlink($bigVideoFile);
        }
    }
    check('nothing stored by rejected uploads', $countMedia() === $beforeRejects);

    $r = upload($mediaPath, $customerToken, '../../böse\\name<>.png', $png, 'image/png');
    check('original name stripped of paths for display', $r['status'] === 201 && ($r['json']['data']['media']['original_name'] ?? '') === 'name<>.png', $r['json']['data']['media']['original_name'] ?? $r['raw']);

    // Max files per request: 6 stored so far, 4 more allowed
    for ($i = 1; $i <= 4; $i++) {
        upload($mediaPath, $customerToken, "extra{$i}.png", $png, 'image/png');
    }
    check('10 files stored', $countMedia() === 10);
    $r = upload($mediaPath, $customerToken, 'elf.png', $png, 'image/png');
    checkError('11th file → 409', $r, 409);
    check('409 names the limit', strpos($r['json']['message'] ?? '', '10 Dateien') !== false);

    // Closed request
    $closedId = (int) ($list[0]['id'] ?? 0);
    $db->exec("UPDATE requests SET status = 'abgeschlossen' WHERE id = {$closedId}");
    checkError('upload to a completed request → 409', upload("/requests/{$closedId}/media", $customerToken, 'a.png', $png, 'image/png'), 409);

    // Download
    $pngId = $uploaded['wand.png']['id'];
    $url = "/requests/{$newId}/media/{$pngId}";
    $r = http('GET', $url, null, auth($customerToken));
    check('owner downloads the exact stored bytes', $r['status'] === 200 && $r['raw'] === file_get_contents($firstFile));
    check('download headers: stored type, nosniff, sandbox CSP, inline', ($r['headers']['content-type'] ?? '') === 'image/png'
        && ($r['headers']['x-content-type-options'] ?? '') === 'nosniff'
        && strpos($r['headers']['content-security-policy'] ?? '', 'sandbox') !== false
        && strpos($r['headers']['content-disposition'] ?? '', 'inline; filename="brovial-BR-') === 0, json_encode($r['headers']));
    $r = http('GET', $url, null, auth($adminToken));
    check('admin downloads any request file', $r['status'] === 200 && $r['raw'] === file_get_contents($firstFile));
    checkError('other customer → 404', http('GET', $url, null, auth($otherToken)), 404);
    checkError('employee → 403', http('GET', $url, null, auth($employeeToken)), 403);
    checkError('no token → 401', http('GET', $url), 401);
    checkError('file id of another request → 404', http('GET', "/requests/{$closedId}/media/{$pngId}", null, auth($customerToken)), 404);
    checkError('unknown file id → 404', http('GET', "/requests/{$newId}/media/999999", null, auth($customerToken)), 404);
    $movId = $uploaded['clip.MOV']['id'];
    $r = http('GET', "/requests/{$newId}/media/{$movId}", null, array_merge(auth($customerToken), ['Range: bytes=4-11']));
    check('Range request → 206 with the requested bytes (video seeking)', $r['status'] === 206 && $r['raw'] === substr($mov, 4, 8) && ($r['headers']['content-range'] ?? '') === 'bytes 4-11/' . strlen($mov), $r['status'] . ' ' . json_encode($r['headers']));
    check('video served as video/quicktime', ($r['headers']['content-type'] ?? '') === 'video/quicktime');
    checkError('invalid Range → 416', http('GET', "/requests/{$newId}/media/{$movId}", null, array_merge(auth($customerToken), ['Range: bytes=500-600'])), 416);

    $r = http('GET', "/requests/{$newId}", null, auth($customerToken));
    $media = $r['json']['data']['request']['media'] ?? [];
    check('request detail lists all 10 files with url, without storage path', count($media) === 10 && isset($media[0]['url']) && !isset($media[0]['file_path']));

    // ============================================================ location data
    echo "\nStandortdaten (EXIF/GPS)\n";

    $r = http('POST', '/requests', $base + ['services' => [['service_id' => 5, 'answers' => $answerAll($q5)]]], auth($customerToken));
    $geoId = (int) ($r['json']['data']['request']['id'] ?? 0);
    $geoPath = "/requests/{$geoId}/media";

    /** TIFF block with Orientation and a GPS IFD (52°31'12.34" N, 13°24'18" E = Berlin). */
    $gpsTiff = static function (int $orientation): string {
        $entry = static fn(int $tag, int $type, int $count, string $value) => pack('vvV', $tag, $type, $count) . str_pad($value, 4, "\0");
        $ifd0 = pack('v', 2)
            . $entry(0x0112, 3, 1, pack('v', $orientation))  // Orientation
            . $entry(0x8825, 4, 1, pack('V', 38))            // GPSInfo IFD at offset 38
            . pack('V', 0);
        $gps = pack('v', 4)
            . $entry(0x0001, 2, 2, "N\0")                      // GPSLatitudeRef
            . $entry(0x0002, 5, 3, pack('V', 92))             // GPSLatitude
            . $entry(0x0003, 2, 2, "E\0")                      // GPSLongitudeRef
            . $entry(0x0004, 5, 3, pack('V', 116))            // GPSLongitude
            . pack('V', 0);
        $lat = pack('VVVVVV', 52, 1, 31, 1, 1234, 100);
        $lon = pack('VVVVVV', 13, 1, 24, 1, 1800, 100);
        return "II*\0" . pack('V', 8) . $ifd0 . $gps . $lat . $lon;
    };
    /** 40×20 image, white, with a red block in the top-left corner. */
    $marked = static function (string $format): string {
        $im = imagecreatetruecolor(40, 20);
        imagefill($im, 0, 0, imagecolorallocate($im, 255, 255, 255));
        imagefilledrectangle($im, 0, 0, 9, 9, imagecolorallocate($im, 255, 0, 0));
        ob_start();
        $format === 'jpeg' ? imagejpeg($im, null, 95) : ($format === 'png' ? imagepng($im) : imagewebp($im, null, 95));
        imagedestroy($im);
        return (string) ob_get_clean();
    };
    $exifOf = static function (string $bytes): array {
        $tmp = tempnam(sys_get_temp_dir(), 'exf');
        file_put_contents($tmp, $bytes);
        $exif = @exif_read_data($tmp, null, true);
        unlink($tmp);
        return is_array($exif) ? $exif : [];
    };
    $isRed = static function (string $bytes, int $x, int $y): bool {
        $im = imagecreatefromstring($bytes);
        $c = imagecolorsforindex($im, imagecolorat($im, $x, $y));
        imagedestroy($im);
        return $c['red'] > 200 && $c['green'] < 80 && $c['blue'] < 80;
    };
    $storedBytes = static function (int $mediaId) use ($db): string {
        $rel = $db->query('SELECT file_path FROM request_media WHERE id = ' . (int) $mediaId)->fetchColumn();
        return (string) file_get_contents(\Brovial\Helpers\MediaStorage::absolutePath((string) $rel));
    };

    // JPEG with GPS + orientation 6 (phone held upright: rotate 90° clockwise)
    $jpegPlain = $marked('jpeg');
    $tiff6 = $gpsTiff(6);
    $jpegGps = substr($jpegPlain, 0, 2) . "\xFF\xE1" . pack('n', 2 + 6 + strlen($tiff6)) . "Exif\0\0" . $tiff6 . substr($jpegPlain, 2);
    $before = $exifOf($jpegGps);
    check('fixture: JPEG really carries GPS + orientation 6', isset($before['GPS']['GPSLatitude']) && ($before['IFD0']['Orientation'] ?? 0) === 6);
    $r = upload($geoPath, $customerToken, 'handy.jpg', $jpegGps, 'image/jpeg');
    if ($r['status'] === 503) {
        // GD is only loaded after an Apache restart; photo uploads fail closed until then.
        check('server can strip photo metadata (GD loaded) – restart Apache', false, $r['json']['message'] ?? '');
        checkError('without GD the photo is refused, not stored with GPS → 503', $r, 503);
        goto video_metadata;
    }
    $id = $r['json']['data']['media']['id'] ?? 0;
    $stored = $storedBytes($id);
    $after = $exifOf($stored);
    check('JPEG upload → 201', $r['status'] === 201, substr($r['raw'], 0, 200));
    check('stored JPEG has no GPS tags', !isset($after['GPS']) && !isset($after['GPS']['GPSLatitude']) && stripos(json_encode(array_keys($after['EXIF'] ?? [])), 'GPS') === false, json_encode(array_keys($after)));
    check('stored JPEG has no EXIF block at all', strpos($stored, "Exif\0\0") === false && !isset($after['IFD0']));
    $info = getimagesizefromstring($stored);
    check('orientation applied: 40×20 became 20×40', $info[0] === 20 && $info[1] === 40, "{$info[0]}x{$info[1]}");
    check('red corner moved to the top-right (rotated clockwise)', $isRed($stored, 15, 4) && !$isRed($stored, 4, 4));
    $dl = http('GET', "/requests/{$geoId}/media/{$id}", null, auth($customerToken));
    check('downloaded JPEG = stored file (no GPS via the API)', $dl['raw'] === $stored && !isset($exifOf($dl['raw'])['GPS']));

    // PNG with eXIf (GPS, orientation 8) and a text chunk mentioning GPS
    $pngPlain = $marked('png');
    $tiff8 = $gpsTiff(8);
    $chunk = static fn(string $type, string $data) => pack('N', strlen($data)) . $type . $data . pack('N', crc32($type . $data));
    $iendPos = strrpos($pngPlain, 'IEND') - 4;
    $pngGps = substr($pngPlain, 0, $iendPos) . $chunk('eXIf', $tiff8) . $chunk('tEXt', "Comment\0GPSLatitude 52.52 GPSLongitude 13.40") . substr($pngPlain, $iendPos);
    check('fixture: PNG carries eXIf + text', strpos($pngGps, 'eXIf') !== false && strpos($pngGps, 'GPSLatitude') !== false && @getimagesizefromstring($pngGps) !== false);
    $r = upload($geoPath, $customerToken, 'plan.png', $pngGps, 'image/png');
    $stored = $storedBytes($r['json']['data']['media']['id'] ?? 0);
    $info = getimagesizefromstring($stored);
    check('PNG upload → 201', $r['status'] === 201, substr($r['raw'], 0, 200));
    check('stored PNG has no eXIf / text chunks / GPS text', strpos($stored, 'eXIf') === false && strpos($stored, 'tEXt') === false && strpos($stored, 'GPS') === false);
    check('PNG orientation 8 applied (rotated counter-clockwise)', $info[0] === 20 && $info[1] === 40 && $isRed($stored, 4, 35) && !$isRed($stored, 4, 4));

    // WebP with an EXIF chunk (VP8X container)
    $webpPlain = $marked('webp');
    $vp8 = substr($webpPlain, 12); // the "VP8 " chunk
    $tiff1 = $gpsTiff(1);
    $exifChunk = 'EXIF' . pack('V', strlen($tiff1)) . $tiff1 . (strlen($tiff1) % 2 ? "\0" : '');
    $vp8x = 'VP8X' . pack('V', 10) . chr(0x08) . "\0\0\0" . substr(pack('V', 39), 0, 3) . substr(pack('V', 19), 0, 3);
    $body = 'WEBP' . $vp8x . $vp8 . $exifChunk;
    $webpGps = 'RIFF' . pack('V', strlen($body)) . $body;
    check('fixture: WebP carries an EXIF chunk and decodes', strpos($webpGps, 'EXIF') !== false && @imagecreatefromstring($webpGps) !== false);
    $r = upload($geoPath, $customerToken, 'decke.webp', $webpGps, 'image/webp');
    $stored = $storedBytes($r['json']['data']['media']['id'] ?? 0);
    check('WebP upload → 201', $r['status'] === 201, substr($r['raw'], 0, 200));
    check('stored WebP has no EXIF / XMP chunk', strpos($stored, 'EXIF') === false && strpos($stored, 'XMP ') === false);

    video_metadata:
    // MP4 with location in udta/©xyz, moov/meta (Apple keys), a timed metadata track, XMP uuid
    $box = static fn(string $type, string $payload) => pack('N', 8 + strlen($payload)) . $type . $payload;
    $hdlr = static fn(string $handler) => $box('hdlr', str_repeat("\0", 8) . $handler . str_repeat("\0", 12) . "\0");
    $xyz = $box('udta', $box("\xA9xyz", pack('nn', 18, 0x15C7) . '+52.5200+013.4050/'));
    $appleMeta = $box('meta', str_repeat("\0", 4) . $hdlr('mdta') . $box('keys', 'com.apple.quicktime.location.ISO6709') . $box('ilst', '+52.5200+013.4050+034.000/'));
    $videoTrak = $box('trak', $box('tkhd', str_repeat("\0", 84)) . $box('mdia', $hdlr('vide') . 'VIDEOTRACKINFO') . $xyz);
    $metaTrak = $box('trak', $box('mdia', $hdlr('meta') . 'TIMEDLOCATIONTRACK'));
    $moov = $box('moov', $box('mvhd', str_repeat("\0", 100)) . $xyz . $appleMeta . $videoTrak . $metaTrak);
    $xmp = $box('uuid', "\xBE\x7A\xCF\xCB\x97\xA9\x42\xE8\x9C\x71\x99\x94\x91\xE3\xAF\xAC" . '<x:xmpmeta><exif:GPSLatitude>52,31.2N</exif:GPSLatitude></x:xmpmeta>');
    $mp4Gps = $box('ftyp', 'isom' . pack('N', 512) . 'isomiso2') . $moov . $xmp . $box('mdat', 'VIDEOSAMPLEDATA');
    $r = upload($geoPath, $customerToken, 'rundgang.mp4', $mp4Gps, 'video/mp4');
    $stored = $storedBytes($r['json']['data']['media']['id'] ?? 0);
    check('MP4 upload → 201 as video/mp4', $r['status'] === 201 && ($r['json']['data']['media']['mime_type'] ?? '') === 'video/mp4', substr($r['raw'], 0, 200));
    check('stored MP4 has the same length (no offsets moved)', strlen($stored) === strlen($mp4Gps));
    check('no coordinates left in the MP4', strpos($stored, '+52.52') === false && strpos($stored, 'ISO6709') === false && strpos($stored, 'GPSLatitude') === false, 'still contains location text');
    check('timed metadata track removed from the index', strpos($stored, 'TIMEDLOCATIONTRACK') === false);
    check('video track and media data untouched', strpos($stored, 'VIDEOTRACKINFO') !== false && strpos($stored, 'VIDEOSAMPLEDATA') !== false && strpos($stored, 'ftypisom') !== false);

    // Database and API never hold location data
    $geoColumns = $db->query("SELECT CONCAT(table_name, '.', column_name) FROM information_schema.columns
        WHERE table_schema = 'brovial_db'
          AND column_name REGEXP '(^|_)(lat|lng|lon|latitude|longitude|gps|geo|geolocation|location|exif|metadata)(_|$)'")->fetchAll(PDO::FETCH_COLUMN);
    check('no location / EXIF columns in the database', $geoColumns === [], implode(', ', $geoColumns));
    $detailRaw = strtolower(http('GET', "/requests/{$geoId}", null, auth($customerToken))['raw']);
    check('request detail JSON has no location fields', strpos($detailRaw, 'gps') === false && strpos($detailRaw, 'latitude') === false && strpos($detailRaw, 'longitude') === false && strpos($detailRaw, 'exif') === false);

    // ============================================================ offers
    echo "\nAngebote\n";

    $offerBody = [
        'items' => [
            ['description' => 'Spachtelarbeiten Q3, Wände', 'quantity' => 42.5, 'unit' => 'm2', 'unit_price' => 18.9, 'service_id' => 5],
            ['description' => 'Spachtelmasse', 'quantity' => 3, 'unit' => 'stueck', 'unit_price' => 24.99, 'item_type' => 'material'],
            ['description' => 'Anfahrt', 'quantity' => 1, 'unit' => 'pauschal', 'unit_price' => 45, 'item_type' => 'sonstiges'],
        ],
        'discount_percent' => 5,
        'notes' => "Preise inkl. Abdeckarbeiten.\nGültig 30 Tage.",
    ];
    $createOffer = static fn(int $requestId, array $body = []) => http('POST', "/admin/requests/{$requestId}/offer", ($body ?: $offerBody), auth($adminToken));

    checkError('create offer without token → 401', http('POST', "/admin/requests/{$newId}/offer", $offerBody), 401);
    checkError('customer cannot create offers → 403', http('POST', "/admin/requests/{$newId}/offer", $offerBody, auth($customerToken)), 403);
    checkError('offer for unknown request → 404', $createOffer(999999), 404);

    $r = $createOffer($newId);
    $o = $r['json']['data']['offer'] ?? [];
    check('admin creates draft → 201, number AN-YYYY-NNNNNN', $r['status'] === 201 && ($o['status'] ?? '') === 'entwurf' && preg_match('/^AN-\d{4}-\d{6}$/', $o['offer_number'] ?? ''), substr($r['raw'], 0, 300));
    check('line totals: 42.5 × 18.90 = 803.25, 3 × 24.99 = 74.97, 1 × 45 = 45.00', array_column($o['items'] ?? [], 'total') === ['803.25', '74.97', '45.00']);
    check('subtotal 923.22, 5 % discount 46.16, net 877.06', ($o['subtotal'] ?? '') === '923.22' && ($o['discount_amount'] ?? '') === '46.16' && ($o['net_total'] ?? '') === '877.06');
    check('19 % VAT 166.64, gross 1043.70', ($o['vat_rate'] ?? '') === '19.00' && ($o['vat_amount'] ?? '') === '166.64' && ($o['gross_total'] ?? '') === '1043.70', json_encode([$o['vat_amount'] ?? null, $o['gross_total'] ?? null]));
    check('valid_until defaults to +30 days', ($o['valid_until'] ?? '') === date('Y-m-d', strtotime('+30 days')));
    check('item fields kept (unit, type, service, quantity)', ($o['items'][0]['unit'] ?? '') === 'm2' && ($o['items'][1]['item_type'] ?? '') === 'material' && ($o['items'][0]['service_id'] ?? 0) === 5 && ($o['items'][0]['quantity'] ?? 0) === 42.5);
    $offer1 = (int) ($o['id'] ?? 0);

    $bad = static function (array $patch) use ($offerBody): array {
        $body = $offerBody;
        foreach ($patch as $k => $v) {
            if (strpos($k, 'items.0.') === 0) {
                $body['items'][0][substr($k, 8)] = $v;
            } else {
                $body[$k] = $v;
            }
        }
        return $body;
    };
    checkError('no items → 422', $createOffer($newId, ['items' => []]), 422, ['items']);
    checkError('quantity 0 → 422', $createOffer($newId, $bad(['items.0.quantity' => 0])), 422, ['items.0.quantity']);
    checkError('quantity with 3 decimals → 422', $createOffer($newId, $bad(['items.0.quantity' => 1.234])), 422, ['items.0.quantity']);
    checkError('quantity as string → 422', $createOffer($newId, $bad(['items.0.quantity' => '42.5'])), 422, ['items.0.quantity']);
    checkError('negative price → 422', $createOffer($newId, $bad(['items.0.unit_price' => -1])), 422, ['items.0.unit_price']);
    checkError('unknown unit → 422', $createOffer($newId, $bad(['items.0.unit' => 'kg'])), 422, ['items.0.unit']);
    checkError('empty description → 422', $createOffer($newId, $bad(['items.0.description' => '  '])), 422, ['items.0.description']);
    checkError('service not part of the request → 422', $createOffer($newId, $bad(['items.0.service_id' => 9])), 422, ['items.0.service_id']);
    checkError('discount 101 % → 422', $createOffer($newId, $bad(['discount_percent' => 101])), 422, ['discount_percent']);
    checkError('valid_until in the past → 422', $createOffer($newId, $bad(['valid_until' => '2020-01-01'])), 422, ['valid_until']);
    $huge = ['items' => array_fill(0, 100, ['description' => 'x', 'quantity' => 999999.99, 'unit' => 'm2', 'unit_price' => 9999999.99])];
    checkError('total beyond DECIMAL(12,2) → 422', $createOffer($newId, $huge), 422, ['total']);

    // Drafts are invisible to customers
    checkError('customer cannot open a draft → 404', http('GET', "/offers/{$offer1}", null, auth($customerToken)), 404);
    check('draft not in customer list', (http('GET', '/offers', null, auth($customerToken))['json']['data']['offers'] ?? [1]) === []);

    $r = http('PUT', "/admin/offers/{$offer1}", ['discount_percent' => 0] + $offerBody, auth($adminToken));
    check('admin edits draft (discount 0 → gross 1098.63)', $r['status'] === 200 && ($r['json']['data']['offer']['gross_total'] ?? '') === '1098.63', $r['json']['data']['offer']['gross_total'] ?? $r['raw']);
    http('PUT', "/admin/offers/{$offer1}", $offerBody, auth($adminToken));

    $r = http('POST', "/admin/offers/{$offer1}/send", null, auth($adminToken));
    check('send → gesendet with sent_at', $r['status'] === 200 && ($r['json']['data']['offer']['status'] ?? '') === 'gesendet' && ($r['json']['data']['offer']['sent_at'] ?? null) !== null);
    $reqStatus = static fn(int $id) => $db->query("SELECT status FROM requests WHERE id = {$id}")->fetchColumn();
    check('request status neu → angebot_erstellt', $reqStatus($newId) === 'angebot_erstellt');
    check('customer notified with link to the offer', (int) $db->query("SELECT COUNT(*) FROM notifications WHERE type = 'offer_sent' AND link = '/angebote/{$offer1}'")->fetchColumn() === 1);
    checkError('send twice → 409', http('POST', "/admin/offers/{$offer1}/send", null, auth($adminToken)), 409);
    checkError('edit after sending → 409', http('PUT', "/admin/offers/{$offer1}", $offerBody, auth($adminToken)), 409);

    $r = http('GET', '/offers', null, auth($customerToken));
    check('customer lists the sent offer', array_column($r['json']['data']['offers'] ?? [], 'id') === [$offer1]);
    $r = http('GET', "/offers/{$offer1}", null, auth($customerToken));
    check('customer sees items and totals, no internal fields', ($r['json']['data']['offer']['gross_total'] ?? '') === '1043.70' && count($r['json']['data']['offer']['items'] ?? []) === 3 && !isset($r['json']['data']['offer']['customer_id']));
    checkError("other customer's offer → 404", http('GET', "/offers/{$offer1}", null, auth($otherToken)), 404);
    checkError('admin on customer offer endpoint → 403', http('GET', "/offers/{$offer1}", null, auth($adminToken)), 403);
    checkError('other customer cannot accept → 404', http('POST', "/offers/{$offer1}/accept", null, auth($otherToken)), 404);

    // A newer offer supersedes the older one
    $offer2 = (int) ($createOffer($newId)['json']['data']['offer']['id'] ?? 0);
    http('POST', "/admin/offers/{$offer2}/send", null, auth($adminToken));
    check('sending a newer offer expires the older one', $db->query("SELECT status FROM offers WHERE id = {$offer1}")->fetchColumn() === 'abgelaufen');
    checkError('accept superseded offer → 409', http('POST', "/offers/{$offer1}/accept", null, auth($customerToken)), 409);

    $r = http('POST', "/offers/{$offer2}/accept", null, auth($customerToken));
    check('customer accepts → angenommen', $r['status'] === 200 && ($r['json']['data']['offer']['status'] ?? '') === 'angenommen' && ($r['json']['data']['offer']['responded_at'] ?? null) !== null);
    check('request status → angenommen', $reqStatus($newId) === 'angenommen');
    check('admins notified about the acceptance', (int) $db->query("SELECT COUNT(*) FROM notifications WHERE type = 'offer_accepted' AND link = '/admin/angebote/{$offer2}'")->fetchColumn() >= 1);
    checkError('accept twice → 409', http('POST', "/offers/{$offer2}/accept", null, auth($customerToken)), 409);
    checkError('decline after accepting → 409', http('POST', "/offers/{$offer2}/decline", [], auth($customerToken)), 409);

    // Decline with reason (on the second request)
    $offer3 = (int) ($createOffer($geoId)['json']['data']['offer']['id'] ?? 0);
    http('POST', "/admin/offers/{$offer3}/send", null, auth($adminToken));
    checkError('decline reason over 1000 characters → 422', http('POST', "/offers/{$offer3}/decline", ['reason' => str_repeat('x', 1001)], auth($customerToken)), 422, ['reason']);
    $r = http('POST', "/offers/{$offer3}/decline", ['reason' => 'Zu teuer, bitte ohne Anfahrt.'], auth($customerToken));
    check('customer declines → abgelehnt', $r['status'] === 200 && ($r['json']['data']['offer']['status'] ?? '') === 'abgelehnt');
    check('decline reason lands in the request chat', (int) $db->query("SELECT COUNT(*) FROM messages WHERE request_id = {$geoId} AND body LIKE '%Zu teuer, bitte ohne Anfahrt.%'")->fetchColumn() === 1);
    check('request stays angebot_erstellt after a decline', $reqStatus($geoId) === 'angebot_erstellt');

    // Expiry
    $offer4 = (int) ($createOffer($geoId)['json']['data']['offer']['id'] ?? 0);
    http('POST', "/admin/offers/{$offer4}/send", null, auth($adminToken));
    $db->exec("UPDATE offers SET valid_until = CURDATE() - INTERVAL 1 DAY WHERE id = {$offer4}");
    check('overdue offer shows as abgelaufen', (http('GET', "/offers/{$offer4}", null, auth($customerToken))['json']['data']['offer']['status'] ?? '') === 'abgelaufen');
    checkError('accept expired offer → 409', http('POST', "/offers/{$offer4}/accept", null, auth($customerToken)), 409);
    $offer5 = (int) ($createOffer($geoId)['json']['data']['offer']['id'] ?? 0);
    $db->exec("UPDATE offers SET valid_until = CURDATE() - INTERVAL 1 DAY WHERE id = {$offer5}");
    checkError('send draft with past validity → 409', http('POST', "/admin/offers/{$offer5}/send", null, auth($adminToken)), 409);

    // Admin request views
    $r = http('GET', '/admin/requests?status=angenommen', null, auth($adminToken));
    check('admin lists requests filtered by status', $r['status'] === 200 && in_array($newId, array_column($r['json']['data']['requests'] ?? [], 'id'), true) && ($r['json']['data']['requests'][0]['customer_name'] ?? '') !== '');
    checkError('invalid status filter → 422', http('GET', '/admin/requests?status=fertig', null, auth($adminToken)), 422, ['status']);
    checkError('customer on admin list → 403', http('GET', '/admin/requests', null, auth($customerToken)), 403);
    $r = http('GET', "/admin/requests/{$newId}", null, auth($adminToken));
    check('admin request detail has customer and offers', ($r['json']['data']['request']['customer']['email'] ?? '') === email('req1') && count($r['json']['data']['request']['offers'] ?? []) === 2);

    // ============================================================ appointments
    echo "\nTermine\n";

    /** First Mon–Sat at least $days days ahead. */
    $workday = static function (int $days): string {
        $t = strtotime("+{$days} days");
        if ((int) date('w', $t) === 0) {
            $t = strtotime('+1 day', $t);
        }
        return date('Y-m-d', $t);
    };
    $day = $workday(3);
    $sunday = date('Y-m-d', strtotime('next sunday', strtotime('+2 days')));
    $slot = static fn(string $from, string $to, ?string $d = null) => ['request_id' => $newId, 'starts_at' => ($d ?? $day) . "T{$from}", 'ends_at' => ($d ?? $day) . "T{$to}"];

    $r = http('POST', '/appointments', $slot('08:00', '12:00') + ['notes' => 'Bitte klingeln bei Müller.'], auth($customerToken));
    $appt1 = (int) ($r['json']['data']['appointment']['id'] ?? 0);
    check('customer requests a slot → 201 angefragt', $r['status'] === 201 && ($r['json']['data']['appointment']['status'] ?? '') === 'angefragt' && ($r['json']['data']['appointment']['starts_at'] ?? '') === "{$day} 08:00:00", substr($r['raw'], 0, 300));
    check('appointment response hides customer_id / employee_id', !array_key_exists('customer_id', $r['json']['data']['appointment'] ?? ['customer_id' => 1]) && !array_key_exists('employee_id', $r['json']['data']['appointment'] ?? ['employee_id' => 1]));
    check('admins notified about the slot request', (int) $db->query("SELECT COUNT(*) FROM notifications WHERE type = 'appointment_requested' AND link = '/admin/termine/{$appt1}'")->fetchColumn() >= 1);

    checkError('request without accepted offer → 409', http('POST', '/appointments', ['request_id' => $geoId] + $slot('08:00', '12:00'), auth($customerToken)), 409);
    checkError("other customer's request → 404", http('POST', '/appointments', $slot('08:00', '12:00'), auth($otherToken)), 404);
    checkError('admin on customer endpoint → 403', http('POST', '/appointments', $slot('08:00', '12:00'), auth($adminToken)), 403);
    checkError('slot today → 422', http('POST', '/appointments', $slot('08:00', '10:00', date('Y-m-d')), auth($customerToken)), 422, ['starts_at']);
    checkError('Sunday → 422', http('POST', '/appointments', $slot('08:00', '10:00', $sunday), auth($customerToken)), 422, ['starts_at']);
    checkError('before 07:00 → 422', http('POST', '/appointments', $slot('06:00', '08:00'), auth($customerToken)), 422, ['starts_at']);
    checkError('not on a quarter hour → 422', http('POST', '/appointments', $slot('08:10', '10:00'), auth($customerToken)), 422, ['starts_at']);
    checkError('ends after 19:00 → 422', http('POST', '/appointments', $slot('17:00', '20:00'), auth($customerToken)), 422, ['ends_at']);
    checkError('shorter than 1 hour → 422', http('POST', '/appointments', $slot('08:00', '08:30'), auth($customerToken)), 422, ['ends_at']);
    checkError('end before start → 422', http('POST', '/appointments', $slot('12:00', '08:00'), auth($customerToken)), 422, ['ends_at']);
    checkError('bad time format → 422', http('POST', '/appointments', ['request_id' => $newId, 'starts_at' => 'morgen früh', 'ends_at' => "{$day}T25:00"], auth($customerToken)), 422, ['starts_at', 'ends_at']);
    checkError('notes over 1000 characters → 422', http('POST', '/appointments', $slot('13:00', '15:00') + ['notes' => str_repeat('x', 1001)], auth($customerToken)), 422, ['notes']);

    $appt2 = (int) (http('POST', '/appointments', $slot('13:00', '15:00'), auth($customerToken))['json']['data']['appointment']['id'] ?? 0);
    http('POST', '/appointments', $slot('15:00', '17:00'), auth($customerToken));
    checkError('4th open slot request → 409', http('POST', '/appointments', $slot('17:00', '18:00'), auth($customerToken)), 409);
    $r = http('GET', '/appointments', null, auth($customerToken));
    check('customer lists own appointments', count($r['json']['data']['appointments'] ?? []) === 3);
    check('other customer sees none', (http('GET', '/appointments', null, auth($otherToken))['json']['data']['appointments'] ?? [1]) === []);

    // Admin calendar and confirmation
    $r = http('GET', "/admin/appointments?from={$day}&to={$day}", null, auth($adminToken));
    check('admin calendar shows the day with customer names', $r['status'] === 200 && count($r['json']['data']['appointments'] ?? []) === 3 && ($r['json']['data']['appointments'][0]['customer_name'] ?? '') !== '');
    checkError('calendar range over 3 months → 422', http('GET', "/admin/appointments?from={$day}&to=2099-01-01", null, auth($adminToken)), 422, ['to']);
    checkError('customer on admin calendar → 403', http('GET', '/admin/appointments', null, auth($customerToken)), 403);
    $employees = http('GET', '/admin/employees', null, auth($adminToken))['json']['data']['employees'] ?? [];
    check('admin lists active employees', count($employees) >= 4);

    $r = http('PUT', "/admin/appointments/{$appt1}", ['status' => 'bestaetigt', 'employee_id' => 1], auth($adminToken));
    check('admin confirms with an employee', $r['status'] === 200 && ($r['json']['data']['appointment']['status'] ?? '') === 'bestaetigt' && ($r['json']['data']['appointment']['employee_name'] ?? '') === 'Lukas B.', substr($r['raw'], 0, 300));
    check('request status angenommen → geplant', $reqStatus($newId) === 'geplant');
    check('customer notified "Termin bestätigt"', (int) $db->query("SELECT COUNT(*) FROM notifications n JOIN users u ON u.id = n.user_id WHERE u.email = " . $db->quote(email('req1')) . " AND n.type = 'appointment_confirmed' AND n.title = 'Termin bestätigt'")->fetchColumn() === 1);
    checkError('same employee, overlapping time → 409', http('POST', '/admin/appointments', $slot('10:00', '11:00') + ['employee_id' => 1], auth($adminToken)), 409, ['employee_id']);
    $r = http('POST', '/admin/appointments', $slot('10:00', '11:00') + ['employee_id' => 2, 'title' => 'Materiallieferung'], auth($adminToken));
    check('other employee at the same time → 201', $r['status'] === 201 && ($r['json']['data']['appointment']['title'] ?? '') === 'Materiallieferung');
    checkError('confirmed → angefragt is not allowed → 409', http('PUT', "/admin/appointments/{$appt1}", ['status' => 'angefragt'], auth($adminToken)), 409, ['status']);
    checkError('unknown employee → 422', http('PUT', "/admin/appointments/{$appt1}", ['employee_id' => 999], auth($adminToken)), 422, ['employee_id']);
    $r = http('PUT', "/admin/appointments/{$appt1}", ['starts_at' => "{$day}T09:00", 'ends_at' => "{$day}T13:00"], auth($adminToken));
    check('admin reschedules → customer notified "Termin verschoben"', $r['status'] === 200 && (int) $db->query("SELECT COUNT(*) FROM notifications WHERE type = 'appointment_rescheduled' AND title = 'Termin verschoben'")->fetchColumn() >= 1);

    // Customer cancellation (24 h rule)
    $r = http('POST', "/appointments/{$appt2}/cancel", null, auth($customerToken));
    check('customer cancels a slot ≥ 24 h ahead → abgesagt', $r['status'] === 200 && ($r['json']['data']['appointment']['status'] ?? '') === 'abgesagt');
    checkError('cancel twice → 409', http('POST', "/appointments/{$appt2}/cancel", null, auth($customerToken)), 409);
    checkError("other customer cannot cancel → 404", http('POST', "/appointments/{$appt1}/cancel", null, auth($otherToken)), 404);
    $soon = date('Y-m-d\TH:00', strtotime('+2 hours'));
    $soonEnd = date('Y-m-d\TH:00', strtotime('+3 hours'));
    $near = (int) (http('POST', '/admin/appointments', ['request_id' => $newId, 'starts_at' => $soon, 'ends_at' => $soonEnd], auth($adminToken))['json']['data']['appointment']['id'] ?? 0);
    checkError('customer cancels < 24 h ahead → 409', http('POST', "/appointments/{$near}/cancel", null, auth($customerToken)), 409);
    checkError('appointment not started yet cannot be done → 409', http('PUT', "/admin/appointments/{$near}", ['status' => 'erledigt'], auth($adminToken)), 409, ['status']);
    $yesterday = date('Y-m-d', strtotime('-1 day'));
    $past = (int) (http('POST', '/admin/appointments', ['request_id' => $newId, 'starts_at' => "{$yesterday}T08:00", 'ends_at' => "{$yesterday}T10:00"], auth($adminToken))['json']['data']['appointment']['id'] ?? 0);
    check('started appointment → erledigt', (http('PUT', "/admin/appointments/{$past}", ['status' => 'erledigt'], auth($adminToken))['json']['data']['appointment']['status'] ?? '') === 'erledigt');
    checkError('done → cancelled is not allowed → 409', http('PUT', "/admin/appointments/{$past}", ['status' => 'abgesagt'], auth($adminToken)), 409, ['status']);

    // ============================================================ chat + notifications
    echo "\nChat und Benachrichtigungen\n";

    $chatPath = "/requests/{$newId}/messages";
    $r = http('POST', $chatPath, ['body' => "Hallo! Kann der Termin auch um 9 Uhr beginnen?\nDanke."], auth($customerToken));
    $m1 = $r['json']['data']['message'] ?? [];
    check('customer writes → 201, own message, full name', $r['status'] === 201 && ($m1['is_own'] ?? false) === true && ($m1['from_customer'] ?? false) === true && ($m1['sender_name'] ?? '') === 'Test Nutzer' && !array_key_exists('sender_id', $m1));
    check('admins notified about the message', (int) $db->query("SELECT COUNT(*) FROM notifications WHERE type = 'message' AND link = '/admin/anfragen/{$newId}/chat'")->fetchColumn() >= 1);

    $r = http('GET', $chatPath, null, auth($adminToken));
    $adminView = $r['json']['data']['messages'] ?? [];
    check('admin reads the chat (customer message marked read)', $r['status'] === 200 && end($adminView)['body'] === $m1['body'] && end($adminView)['is_own'] === false && (int) $db->query("SELECT COUNT(*) FROM messages WHERE id = {$m1['id']} AND read_at IS NOT NULL")->fetchColumn() === 1);

    $r = http('POST', $chatPath, ['body' => 'Ja, 9 Uhr passt. Wir haben den Termin verschoben.'], auth($adminToken));
    $m2 = $r['json']['data']['message'] ?? [];
    check('admin replies as "BROVIAL"', $r['status'] === 201 && ($m2['sender_name'] ?? '') === 'BROVIAL' && ($m2['from_customer'] ?? true) === false);
    $unread = static fn() => (int) (array_values(array_filter(http('GET', '/requests', null, auth($customerToken))['json']['data']['requests'] ?? [], static fn($q) => $q['id'] === $newId))[0]['unread_messages'] ?? -1);
    check('customer sees 1 unread message in the request list', $unread() === 1);
    $r = http('GET', $chatPath . '?after_id=' . $m1['id'], null, auth($customerToken));
    check('polling with after_id returns only newer messages', array_column($r['json']['data']['messages'] ?? [], 'id') === [$m2['id']]);
    check('reading the chat clears the unread count', $unread() === 0);

    checkError('empty message → 422', http('POST', $chatPath, ['body' => '   '], auth($customerToken)), 422, ['body']);
    checkError('message over 2000 characters → 422', http('POST', $chatPath, ['body' => str_repeat('x', 2001)], auth($customerToken)), 422, ['body']);
    checkError("other customer's chat → 404", http('GET', $chatPath, null, auth($otherToken)), 404);
    checkError('employee → 403', http('GET', $chatPath, null, auth($employeeToken)), 403);
    checkError('chat without token → 401', http('GET', $chatPath), 401);
    checkError('after_id=abc → 422', http('GET', $chatPath . '?after_id=abc', null, auth($customerToken)), 422, ['after_id']);
    $statuses = [];
    for ($i = 0; $i < 22; $i++) {
        $statuses[] = http('POST', "/requests/{$geoId}/messages", ['body' => "Nachricht {$i}"], auth($customerToken))['status'];
    }
    check('message rate limit: 429 after 20 per minute', in_array(429, $statuses, true) && count(array_filter($statuses, static fn($s) => $s === 201)) <= 20, implode(',', $statuses));

    $r = http('GET', '/notifications', null, auth($customerToken));
    $types = array_column($r['json']['data']['notifications'] ?? [], 'type');
    check('customer notifications: offer, appointment, message', in_array('offer_sent', $types, true) && in_array('appointment_confirmed', $types, true) && in_array('message', $types, true));
    $unreadBefore = (int) ($r['json']['data']['unread'] ?? 0);
    $firstId = (int) ($r['json']['data']['notifications'][0]['id'] ?? 0);
    $r = http('POST', "/notifications/{$firstId}/read", null, auth($customerToken));
    check('mark one as read → unread − 1', $r['status'] === 200 && ($r['json']['data']['unread'] ?? -1) === $unreadBefore - 1);
    checkError("other user's notification → 404", http('POST', "/notifications/{$firstId}/read", null, auth($otherToken)), 404);
    $r = http('POST', '/notifications/read-all', null, auth($customerToken));
    check('read-all → 0 unread', $r['status'] === 200 && (http('GET', '/notifications', null, auth($customerToken))['json']['data']['unread'] ?? -1) === 0);

    // ============================================================ invoices
    echo "\nRechnungen\n";

    $today = date('Y-m-d');
    $r = http('POST', '/admin/invoices', ['request_id' => $newId, 'offer_id' => $offer2, 'notes' => 'Vielen Dank für die gute Zusammenarbeit.'], auth($adminToken));
    $inv1 = $r['json']['data']['invoice'] ?? [];
    check('admin invoices the accepted offer → 201 RE-YYYY-NNNNN', $r['status'] === 201 && preg_match('/^RE-\d{4}-\d{5}$/', $inv1['invoice_number'] ?? ''), substr($r['raw'], 0, 300));
    check('invoice totals equal the offer (gross 1043.70, 5 % discount)', ($inv1['gross_total'] ?? '') === '1043.70' && ($inv1['discount_percent'] ?? '') === '5.00' && ($inv1['vat_amount'] ?? '') === '166.64' && count($inv1['items'] ?? []) === 3);
    check('status offen, due in 14 days, service date = issue date', ($inv1['status'] ?? '') === 'offen' && ($inv1['due_date'] ?? '') === date('Y-m-d', strtotime('+14 days')) && ($inv1['service_date'] ?? '') === $today);
    check('notes kept, no storage path in the response', ($inv1['notes'] ?? '') === 'Vielen Dank für die gute Zusammenarbeit.' && !isset($inv1['pdf_path']) && ($inv1['pdf_url'] ?? '') === "/invoices/{$inv1['id']}/pdf");
    check('customer notified about the invoice', (int) $db->query("SELECT COUNT(*) FROM notifications WHERE type = 'invoice_created' AND link = '/rechnungen/{$inv1['id']}'")->fetchColumn() === 1);
    checkError('second invoice for the same offer → 409', http('POST', '/admin/invoices', ['request_id' => $newId, 'offer_id' => $offer2], auth($adminToken)), 409);
    checkError('invoice from a declined offer → 409', http('POST', '/admin/invoices', ['request_id' => $geoId, 'offer_id' => $offer3], auth($adminToken)), 409);
    checkError('offer of another request → 404', http('POST', '/admin/invoices', ['request_id' => $geoId, 'offer_id' => $offer2], auth($adminToken)), 404);

    $own = ['request_id' => $geoId, 'items' => [['description' => 'Nacharbeiten', 'quantity' => 2, 'unit' => 'std', 'unit_price' => 55]]];
    $r = http('POST', '/admin/invoices', $own + ['service_date' => date('Y-m-d', strtotime('-3 days'))], auth($adminToken));
    $inv2 = $r['json']['data']['invoice'] ?? [];
    check('invoice with own items: 2 × 55.00 + 19 % = 130.90', $r['status'] === 201 && ($inv2['net_total'] ?? '') === '110.00' && ($inv2['gross_total'] ?? '') === '130.90', substr($r['raw'], 0, 300));
    check('invoice numbers are consecutive', (int) substr($inv2['invoice_number'] ?? '', 8) === (int) substr($inv1['invoice_number'] ?? '', 8) + 1);
    checkError('offer_id and items together → 422', http('POST', '/admin/invoices', $own + ['offer_id' => $offer2], auth($adminToken)), 422, ['items']);
    checkError('issue date in the future → 422', http('POST', '/admin/invoices', $own + ['issue_date' => date('Y-m-d', strtotime('+1 day'))], auth($adminToken)), 422, ['issue_date']);
    checkError('service date after issue date → 422', http('POST', '/admin/invoices', $own + ['service_date' => date('Y-m-d', strtotime('+1 day'))], auth($adminToken)), 422, ['service_date']);
    checkError('due date before issue date → 422', http('POST', '/admin/invoices', $own + ['due_date' => date('Y-m-d', strtotime('-1 day'))], auth($adminToken)), 422, ['due_date']);
    checkError('invalid own items → 422', http('POST', '/admin/invoices', ['request_id' => $geoId, 'items' => [['description' => '', 'quantity' => 0]]], auth($adminToken)), 422, ['items.0.description', 'items.0.quantity']);
    checkError('unknown request → 404', http('POST', '/admin/invoices', ['request_id' => 999999] + array_slice($own, 1), auth($adminToken)), 404);
    checkError('customer cannot create invoices → 403', http('POST', '/admin/invoices', $own, auth($customerToken)), 403);

    // Customer view
    $r = http('GET', '/invoices', null, auth($customerToken));
    check('customer lists both invoices', count($r['json']['data']['invoices'] ?? []) === 2);
    $r = http('GET', "/invoices/{$inv1['id']}", null, auth($customerToken));
    check('customer invoice detail without internal ids', $r['status'] === 200 && !isset($r['json']['data']['invoice']['customer_id']) && !isset($r['json']['data']['invoice']['pdf_path']));
    checkError("other customer's invoice → 404", http('GET', "/invoices/{$inv1['id']}", null, auth($otherToken)), 404);
    checkError('admin on customer invoice endpoint → 403', http('GET', "/invoices/{$inv1['id']}", null, auth($adminToken)), 403);

    // PDF
    $r = http('GET', "/invoices/{$inv1['id']}/pdf", null, auth($customerToken));
    $pdf = $r['raw'];
    check('owner downloads the PDF', $r['status'] === 200 && ($r['headers']['content-type'] ?? '') === 'application/pdf' && strpos($pdf, '%PDF-1.4') === 0 && substr(rtrim($pdf), -5) === '%%EOF');
    check('PDF is a download named after the number', strpos($r['headers']['content-disposition'] ?? '', "attachment; filename=\"Rechnung-{$inv1['invoice_number']}.pdf\"") === 0);
    check('PDF contains number, dates, VAT and gross total', strpos($pdf, "Rechnung {$inv1['invoice_number']}") !== false && strpos($pdf, 'Leistungsdatum') !== false && strpos($pdf, 'Umsatzsteuer 19 %') !== false && strpos($pdf, '1.043,70') !== false && strpos($pdf, 'USt-IdNr.') !== false);
    check('PDF text uses WinAnsi (umlaut ü and € encoded)', strpos($pdf, "f\xFCr") !== false && strpos($pdf, "\x80") !== false && strpos($pdf, 'für') === false);
    $storedPdf = \Brovial\Models\Invoice::pdfPath((string) $db->query("SELECT pdf_path FROM invoices WHERE id = {$inv1['id']}")->fetchColumn());
    check('PDF stored outside the web root, identical to the download', is_file($storedPdf) && file_get_contents($storedPdf) === $pdf && stripos(realpath($storedPdf), realpath('C:/xampp/htdocs')) !== 0);
    check('admin downloads any invoice PDF', http('GET', "/invoices/{$inv1['id']}/pdf", null, auth($adminToken))['raw'] === $pdf);
    checkError("other customer's PDF → 404", http('GET', "/invoices/{$inv1['id']}/pdf", null, auth($otherToken)), 404);
    checkError('employee → 403', http('GET', "/invoices/{$inv1['id']}/pdf", null, auth($employeeToken)), 403);
    checkError('PDF without auth → 401', http('GET', "/invoices/{$inv1['id']}/pdf"), 401);

    // Short-lived download link (for browsers / url_launcher)
    $r = http('POST', "/invoices/{$inv1['id']}/pdf-link", null, auth($customerToken));
    $link = $r['json']['data']['url'] ?? '';
    check('pdf-link returns a 5-minute URL', $r['status'] === 200 && ($r['json']['data']['expires_in'] ?? 0) === 300 && strpos($link, "/invoices/{$inv1['id']}/pdf?token=") === 0);
    check('link works without Authorization header', http('GET', $link)['raw'] === $pdf);
    $linkToken = substr($link, strpos($link, '=') + 1);
    checkError('link token for another invoice → 401', http('GET', "/invoices/{$inv2['id']}/pdf?token={$linkToken}"), 401);
    checkError('tampered link token → 401', http('GET', "/invoices/{$inv1['id']}/pdf?token=" . substr($linkToken, 0, -2) . 'xx'), 401);
    $expiredLink = Jwt::encode(['iss' => 'brovial-download', 'sub' => (string) $claims['sub'], 'inv' => $inv1['id'], 'iat' => time() - 900, 'exp' => time() - 600], $secret);
    checkError('expired link → 401', http('GET', "/invoices/{$inv1['id']}/pdf?token={$expiredLink}"), 401);
    checkError('normal API token is not a download token → 401', http('GET', "/invoices/{$inv1['id']}/pdf?token={$customerToken}"), 401);
    checkError("other customer cannot get a link → 404", http('POST', "/invoices/{$inv1['id']}/pdf-link", null, auth($otherToken)), 404);

    // Admin status changes
    $r = http('GET', '/admin/invoices?status=offen', null, auth($adminToken));
    check('admin lists open invoices', in_array($inv1['id'], array_column($r['json']['data']['invoices'] ?? [], 'id'), true));
    $r = http('POST', "/admin/invoices/{$inv1['id']}/paid", null, auth($adminToken));
    check('mark paid → bezahlt with paid_at', $r['status'] === 200 && ($r['json']['data']['invoice']['status'] ?? '') === 'bezahlt' && ($r['json']['data']['invoice']['paid_at'] ?? null) !== null);
    checkError('pay twice → 409', http('POST', "/admin/invoices/{$inv1['id']}/paid", null, auth($adminToken)), 409);
    $r = http('POST', "/admin/invoices/{$inv2['id']}/cancel", null, auth($adminToken));
    $storno2 = $r['json']['data']['storno'] ?? [];
    check('cancel an open invoice → storniert + Stornorechnung (201)', $r['status'] === 201 && ($r['json']['data']['invoice']['status'] ?? '') === 'storniert' && ($storno2['status'] ?? '') === 'storno', substr($r['raw'], 0, 300));
    $r = http('POST', '/admin/invoices', $own + ['issue_date' => date('Y-m-d', strtotime('-30 days')), 'due_date' => date('Y-m-d', strtotime('-10 days'))], auth($adminToken));
    $overdueId = $r['json']['data']['invoice']['id'] ?? 0;
    $statuses = array_column(http('GET', '/invoices', null, auth($customerToken))['json']['data']['invoices'] ?? [], 'status', 'id');
    check('open invoice past its due date shows as ueberfaellig', ($statuses[$overdueId] ?? '') === 'ueberfaellig');
    checkError('invalid status filter → 422', http('GET', '/admin/invoices?status=egal', null, auth($adminToken)), 422, ['status']);

    // ============================================================ admin: dashboard, status, customers
    echo "\nAdmin: Dashboard, Status, Kunden\n";

    $r = http('GET', '/admin/dashboard', null, auth($adminToken));
    $d = $r['json']['data']['dashboard'] ?? [];
    $dbCount = static fn(string $sql) => (int) $db->query($sql)->fetchColumn();
    check('dashboard → 200 with all sections', $r['status'] === 200 && isset($d['requests'], $d['offers'], $d['revenue'], $d['invoices'], $d['appointments'], $d['recent_requests']));
    check('request counts per status match the database', array_sum($d['requests']['by_status'] ?? []) === $dbCount('SELECT COUNT(*) FROM requests') && ($d['requests']['open'] ?? -1) === $dbCount("SELECT COUNT(*) FROM requests WHERE status = 'neu'"));
    check('invoice counts match (open / overdue)', ($d['invoices']['open_count'] ?? -1) === $dbCount("SELECT COUNT(*) FROM invoices WHERE status = 'offen'") && ($d['invoices']['overdue_count'] ?? -1) === $dbCount("SELECT COUNT(*) FROM invoices WHERE status = 'ueberfaellig'"));
    check('revenue this month includes the paid invoice (net 877.06)', (float) ($d['revenue']['month_net'] ?? 0) >= 877.06 && preg_match('/^\d+\.\d{2}$/', $d['revenue']['month_gross'] ?? ''));
    check('upcoming appointments listed with customer name', count($d['appointments']['upcoming'] ?? []) >= 1 && isset($d['appointments']['upcoming'][0]['customer_name']));
    checkError('customer on dashboard → 403', http('GET', '/admin/dashboard', null, auth($customerToken)), 403);
    checkError('employee on dashboard → 403', http('GET', '/admin/dashboard', null, auth($employeeToken)), 403);

    $setStatus = static fn(int $id, string $status, string $token) => http('PUT', "/admin/requests/{$id}/status", ['status' => $status], auth($token));
    check('request is geplant after the confirmed appointment', $reqStatus($newId) === 'geplant');
    $r = $setStatus($newId, 'in_arbeit', $adminToken);
    check('geplant → in_arbeit → 200, returns the request', $r['status'] === 200 && ($r['json']['data']['request']['status'] ?? '') === 'in_arbeit');
    check('customer notified about the status', $dbCount("SELECT COUNT(*) FROM notifications WHERE type = 'request_status' AND link = '/anfragen/{$newId}'") === 1);
    check('in_arbeit → abgeschlossen → 200', $setStatus($newId, 'abgeschlossen', $adminToken)['status'] === 200 && $reqStatus($newId) === 'abgeschlossen');
    checkError('abgeschlossen → in_arbeit is not allowed → 409', $setStatus($newId, 'in_arbeit', $adminToken), 409, ['status']);
    checkError('abgeschlossen → storniert is not allowed → 409', $setStatus($newId, 'storniert', $adminToken), 409, ['status']);
    checkError('unknown status → 422', $setStatus($newId, 'fertig', $adminToken), 422, ['status']);
    checkError('customer cannot change the status → 403', $setStatus($newId, 'storniert', $customerToken), 403);
    checkError('unknown request → 404', $setStatus(999999, 'storniert', $adminToken), 404);
    $openAppt = (int) (http('POST', '/admin/appointments', ['request_id' => $geoId, 'starts_at' => "{$day}T14:00", 'ends_at' => "{$day}T15:00"], auth($adminToken))['json']['data']['appointment']['id'] ?? 0);
    $draftOffer = (int) ($createOffer($geoId)['json']['data']['offer']['id'] ?? 0);
    $r = $setStatus($geoId, 'storniert', $adminToken);
    check('cancel a request → storniert', $r['status'] === 200 && $reqStatus($geoId) === 'storniert');
    check('cancelling expires open offers and cancels open appointments',
        $db->query("SELECT status FROM offers WHERE id = {$draftOffer}")->fetchColumn() === 'abgelaufen'
        && $db->query("SELECT status FROM appointments WHERE id = {$openAppt}")->fetchColumn() === 'abgesagt');
    checkError('no offer can be sent for a cancelled request → 409', http('POST', "/admin/offers/{$draftOffer}/send", null, auth($adminToken)), 409);

    $r = http('GET', '/admin/customers?search=' . urlencode('req1'), null, auth($adminToken));
    $found = $r['json']['data']['customers'] ?? [];
    check('customer search by email', $r['status'] === 200 && count($found) === 1 && $found[0]['email'] === email('req1') && $found[0]['request_count'] === $dbCount('SELECT COUNT(*) FROM requests r JOIN users u ON u.id = r.customer_id WHERE u.email = ' . $db->quote(email('req1'))), json_encode($found[0] ?? null));
    check('search treats % literally', (http('GET', '/admin/customers?search=' . urlencode('%'), null, auth($adminToken))['json']['data']['meta']['total'] ?? -1) === 0);
    checkError('search over 100 characters → 422', http('GET', '/admin/customers?search=' . str_repeat('x', 101), null, auth($adminToken)), 422, ['search']);
    $cid = $found[0]['id'] ?? 0;
    $r = http('GET', "/admin/customers/{$cid}", null, auth($adminToken));
    check('customer detail with requests and paid total', $r['status'] === 200 && count($r['json']['data']['customer']['requests'] ?? []) === ($found[0]['request_count'] ?? -1) && ($r['json']['data']['customer']['invoices']['paid'] ?? '') === '1043.70');
    checkError('admin user is not a customer → 404', http('GET', '/admin/customers/1', null, auth($adminToken)), 404);
    checkError('customer on customer list → 403', http('GET', '/admin/customers', null, auth($customerToken)), 403);

    // ============================================================ admin: employees
    echo "\nAdmin: Mitarbeiter\n";

    $empBody = static fn(string $tag, array $extra = []) => $extra + [
        'first_name' => 'Test', 'last_name' => "Monteur {$tag}", 'email' => email("emp-{$tag}"),
        'phone' => '+49 30 123-456', 'position' => 'Monteur', 'hourly_rate' => 45.5, 'calendar_color' => '#1565c0',
    ];
    $r = http('GET', '/admin/employees', null, auth($adminToken));
    $list = $r['json']['data']['employees'] ?? [];
    check('employee list: active only, with counts, without user_id', $r['status'] === 200 && count($list) >= 4
        && !in_array(false, array_column($list, 'is_active'), true) && isset($list[0]['upcoming_count'], $list[0]['has_login']) && !array_key_exists('user_id', $list[0]));
    foreach ([['GET', '/admin/employees'], ['POST', '/admin/employees'], ['GET', '/admin/employees/1'], ['PUT', '/admin/employees/1'],
              ['DELETE', '/admin/employees/1'], ['POST', '/admin/employees/1/activate'], ['POST', '/admin/employees/1/deactivate'], ['GET', '/admin/appointments/1']] as [$m, $p]) {
        checkError("{$m} {$p} without token → 401", http($m, $p, $m === 'GET' ? null : []), 401);
        checkError("{$m} {$p} as customer → 403", http($m, $p, $m === 'GET' ? null : [], auth($customerToken)), 403);
        checkError("{$m} {$p} as employee → 403", http($m, $p, $m === 'GET' ? null : [], auth($employeeToken)), 403);
    }
    checkError('invalid status filter → 422', http('GET', '/admin/employees?status=egal', null, auth($adminToken)), 422, ['status']);

    checkError('create without names → 422', http('POST', '/admin/employees', ['first_name' => ' ', 'last_name' => ''], auth($adminToken)), 422, ['first_name', 'last_name']);
    checkError('bad email, phone, colour, rate → 422', http('POST', '/admin/employees', $empBody('x', [
        'email' => 'kein-mail', 'phone' => 'ruf mich an', 'calendar_color' => 'gelb', 'hourly_rate' => 12.345,
    ]), auth($adminToken)), 422, ['email', 'phone', 'calendar_color', 'hourly_rate']);
    checkError('negative hourly rate → 422', http('POST', '/admin/employees', $empBody('x', ['hourly_rate' => -1]), auth($adminToken)), 422, ['hourly_rate']);
    checkError('hourly rate as string → 422', http('POST', '/admin/employees', $empBody('x', ['hourly_rate' => '45']), auth($adminToken)), 422, ['hourly_rate']);

    $r = http('POST', '/admin/employees', $empBody('a', ['first_name' => "O'Brien"]), auth($adminToken));
    $empA = $r['json']['data']['employee'] ?? [];
    check('create employee → 201, colour upper case, rate as decimal string', $r['status'] === 201 && ($empA['calendar_color'] ?? '') === '#1565C0'
        && ($empA['hourly_rate'] ?? '') === '45.50' && ($empA['first_name'] ?? '') === "O'Brien" && ($empA['is_active'] ?? false) === true && ($empA['has_login'] ?? true) === false, substr($r['raw'], 0, 300));
    $empA = (int) ($empA['id'] ?? 0);
    checkError('same email twice → 409', http('POST', '/admin/employees', $empBody('a'), auth($adminToken)), 409, ['email']);
    $r = http('POST', '/admin/employees', $empBody('b', ['email' => null, 'phone' => null, 'position' => null, 'hourly_rate' => null, 'calendar_color' => null]), auth($adminToken));
    check('optional fields may be empty (default colour #FFC400)', $r['status'] === 201 && ($r['json']['data']['employee']['calendar_color'] ?? '') === '#FFC400' && array_key_exists('email', $r['json']['data']['employee'] ?? []) && $r['json']['data']['employee']['email'] === null);
    $empB = (int) ($r['json']['data']['employee']['id'] ?? 0);
    $r = http('PUT', "/admin/employees/{$empB}", $empBody('b', ['position' => 'Vorarbeiter', 'calendar_color' => '#2E7D32']), auth($adminToken));
    check('update employee → 200', $r['status'] === 200 && ($r['json']['data']['employee']['position'] ?? '') === 'Vorarbeiter' && ($r['json']['data']['employee']['email'] ?? '') === email('emp-b'));
    checkError('update with another employee\'s email → 409', http('PUT', "/admin/employees/{$empB}", $empBody('a'), auth($adminToken)), 409, ['email']);
    checkError('update unknown employee → 404', http('PUT', '/admin/employees/999999', $empBody('z'), auth($adminToken)), 404);
    $r = http('GET', "/admin/employees/{$empA}", null, auth($adminToken));
    check('employee detail with (empty) upcoming list', $r['status'] === 200 && ($r['json']['data']['employee']['upcoming'] ?? null) === []);
    checkError('unknown employee → 404', http('GET', '/admin/employees/999999', null, auth($adminToken)), 404);

    // ============================================================ admin: calendar, double booking
    echo "\nAdmin: Kalender und Doppelbuchungen\n";

    $r = http('POST', '/requests', $base + ['services' => [['service_id' => 5, 'answers' => $answerAll($q5)]]], auth($customerToken));
    $calId = (int) ($r['json']['data']['request']['id'] ?? 0);
    $d2 = $workday(10);
    $book = static fn(string $from, string $to, ?int $emp, array $extra = []) => http('POST', '/admin/appointments',
        $extra + ['request_id' => $calId, 'starts_at' => "{$d2}T{$from}", 'ends_at' => "{$d2}T{$to}", 'employee_id' => $emp], auth($adminToken));
    $notices = static fn(string $type) => $db->query("SELECT n.title, n.body FROM notifications n JOIN users u ON u.id = n.user_id
        WHERE u.email = " . $db->quote(email('req1')) . " AND n.type = " . $db->quote($type) . ' ORDER BY n.id')->fetchAll();

    $before = count($notices('appointment_confirmed'));
    $r = $book('08:00', '12:00', $empA);
    $apA = (int) ($r['json']['data']['appointment']['id'] ?? 0);
    check('book employee 08–12 → 201 with colour and customer', $r['status'] === 201 && ($r['json']['data']['appointment']['employee_color'] ?? '') === '#1565C0' && ($r['json']['data']['appointment']['customer_name'] ?? '') !== '', substr($r['raw'], 0, 300));
    $last = $notices('appointment_confirmed');
    check('customer notified: confirmed, with time and employee', count($last) === $before + 1 && strpos(end($last)['body'], "08:00–12:00 Uhr · O'Brien M.") !== false, json_encode(end($last)));

    $r = $book('10:00', '14:00', $empA);
    checkError('overlapping booking of the same employee → 409', $r, 409, ['employee_id']);
    check('conflict message names the employee and the booked slot', strpos($r['json']['message'] ?? '', "O'Brien Monteur a ist zu dieser Zeit bereits eingeplant") === 0
        && strpos($r['json']['message'] ?? '', '08:00–12:00 Uhr') !== false, $r['json']['message'] ?? '');
    checkError('slot inside another one → 409', $book('09:00', '10:00', $empA), 409, ['employee_id']);
    checkError('slot around another one → 409', $book('07:00', '13:00', $empA), 409, ['employee_id']);
    checkError('proposal (angefragt) also may not overlap → 409', $book('11:00', '13:00', $empA, ['status' => 'angefragt']), 409, ['employee_id']);
    $r = $book('12:00', '14:00', $empA);
    $apC = (int) ($r['json']['data']['appointment']['id'] ?? 0);
    check('back-to-back slot (12:00 after 08–12) → 201', $r['status'] === 201);
    check('other employee at the same time → 201', $book('08:00', '12:00', $empB)['status'] === 201);
    $r = $book('10:00', '11:00', null, ['status' => 'angefragt']);
    $apOpen = (int) ($r['json']['data']['appointment']['id'] ?? 0);
    check('unassigned proposal may overlap → 201', $r['status'] === 201);
    checkError('confirming it with the busy employee → 409', http('PUT', "/admin/appointments/{$apOpen}", ['status' => 'bestaetigt', 'employee_id' => $empA], auth($adminToken)), 409, ['employee_id']);
    checkError('rescheduling into a busy slot → 409', http('PUT', "/admin/appointments/{$apA}", ['starts_at' => "{$d2}T13:00", 'ends_at' => "{$d2}T15:00"], auth($adminToken)), 409, ['employee_id']);
    check('nothing was saved by the refused changes', $db->query("SELECT CONCAT(starts_at, '/', status) FROM appointments WHERE id = {$apA}")->fetchColumn() === "{$d2} 08:00:00/bestaetigt"
        && $db->query("SELECT status FROM appointments WHERE id = {$apOpen}")->fetchColumn() === 'angefragt');

    // Parallel requests for the same employee and slot: the row lock lets only one through.
    $mh = curl_multi_init();
    $handles = [];
    foreach (['15:00', '15:30'] as $from) {
        $ch = curl_init($BASE . '/admin/appointments');
        curl_setopt_array($ch, [
            CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 30,
            CURLOPT_HTTPHEADER => ['Content-Type: application/json', "Authorization: Bearer {$adminToken}"],
            CURLOPT_POSTFIELDS => json_encode(['request_id' => $calId, 'starts_at' => "{$d2}T{$from}", 'ends_at' => "{$d2}T17:00", 'employee_id' => $empB]),
        ]);
        curl_multi_add_handle($mh, $ch);
        $handles[] = $ch;
    }
    do {
        curl_multi_exec($mh, $running);
        curl_multi_select($mh, 1.0);
    } while ($running > 0);
    $codes = array_map(static fn($ch) => curl_getinfo($ch, CURLINFO_RESPONSE_CODE), $handles);
    sort($codes);
    check('two parallel overlapping bookings → one 201, one 409', $codes === [201, 409], json_encode($codes));
    foreach ($handles as $ch) {
        curl_multi_remove_handle($mh, $ch);
    }
    curl_multi_close($mh);

    $before = count($notices('appointment_rescheduled'));
    $r = http('PUT', "/admin/appointments/{$apA}", ['starts_at' => "{$d2}T07:00", 'ends_at' => "{$d2}T11:00"], auth($adminToken));
    $last = $notices('appointment_rescheduled');
    check('reschedule into a free slot → 200', $r['status'] === 200 && ($r['json']['data']['appointment']['starts_at'] ?? '') === "{$d2} 07:00:00");
    check('customer notified: new and previous time', count($last) === $before + 1 && end($last)['title'] === 'Termin verschoben'
        && strpos(end($last)['body'], '07:00–11:00 Uhr') !== false && strpos(end($last)['body'], '(bisher ') !== false && strpos(end($last)['body'], '08:00–12:00 Uhr') !== false, json_encode(end($last)));
    $r = http('PUT', "/admin/appointments/{$apC}", ['status' => 'abgesagt'], auth($adminToken));
    check('cancel → customer notified "Termin abgesagt"', $r['status'] === 200 && (($c = $notices('appointment_cancelled')) !== [] && $c[count($c) - 1]['title'] === 'Termin abgesagt'));
    check('a cancelled appointment frees the employee', $book('12:00', '14:00', $empA)['status'] === 201);
    checkError('cancelled appointment cannot be moved → 409', http('PUT', "/admin/appointments/{$apC}", ['starts_at' => "{$d2}T16:00", 'ends_at' => "{$d2}T17:00"], auth($adminToken)), 409, ['status']);
    checkError('appointment in the future cannot be done → 409', http('PUT', "/admin/appointments/{$apA}", ['status' => 'erledigt'], auth($adminToken)), 409, ['status']);

    $yesterday = date('Y-m-d', strtotime('-1 day'));
    $r = http('POST', '/admin/appointments', ['request_id' => $calId, 'starts_at' => "{$yesterday}T07:00", 'ends_at' => "{$yesterday}T09:00", 'employee_id' => $empA], auth($adminToken));
    $apPast = (int) ($r['json']['data']['appointment']['id'] ?? 0);
    $before = count($notices('appointment_completed'));
    $r = http('PUT', "/admin/appointments/{$apPast}", ['status' => 'erledigt'], auth($adminToken));
    check('complete a started appointment → 200 erledigt', $r['status'] === 200 && ($r['json']['data']['appointment']['status'] ?? '') === 'erledigt');
    check('customer notified "Termin erledigt"', count($notices('appointment_completed')) === $before + 1);
    checkError('done appointment cannot get another employee → 409', http('PUT', "/admin/appointments/{$apPast}", ['employee_id' => $empB], auth($adminToken)), 409, ['status']);
    check('done appointment still takes notes', (http('PUT', "/admin/appointments/{$apPast}", ['notes' => 'Abnahme ohne Mängel.'], auth($adminToken))['json']['data']['appointment']['notes'] ?? '') === 'Abnahme ohne Mängel.');
    checkError('appointment for a cancelled request → 409', http('POST', '/admin/appointments', ['request_id' => $geoId, 'starts_at' => "{$d2}T08:00", 'ends_at' => "{$d2}T09:00"], auth($adminToken)), 409);

    $r = http('GET', "/admin/appointments?from={$d2}&to={$d2}&employee_id={$empA}", null, auth($adminToken));
    $cal = $r['json']['data']['appointments'] ?? [];
    check('calendar filtered by employee', $r['status'] === 200 && count($cal) === 3 && array_unique(array_column($cal, 'employee_id')) === [$empA], json_encode(array_column($cal, 'id')));
    $r = http('GET', "/admin/appointments?from={$d2}&to={$d2}&employee_id={$empA}&cancelled=0", null, auth($adminToken));
    check('calendar without cancelled appointments', !in_array('abgesagt', array_column($r['json']['data']['appointments'] ?? [], 'status'), true) && count($r['json']['data']['appointments'] ?? []) === 2);
    checkError('employee filter must be a positive number → 422', http('GET', '/admin/appointments?employee_id=abc', null, auth($adminToken)), 422, ['employee_id']);
    $r = http('GET', "/admin/appointments/{$apA}", null, auth($adminToken));
    $a = $r['json']['data']['appointment'] ?? [];
    check('appointment detail with customer, address and request', $r['status'] === 200 && ($a['city'] ?? '') !== '' && ($a['request_status'] ?? '') === 'neu' && array_key_exists('customer_phone', $a) && ($a['customer_name'] ?? '') !== '' && is_int($a['employee_id'] ?? null));
    checkError('unknown appointment → 404', http('GET', '/admin/appointments/999999', null, auth($adminToken)), 404);
    $r = http('GET', "/admin/requests/{$calId}", null, auth($adminToken));
    check('admin request detail lists its appointments', count($r['json']['data']['request']['appointments'] ?? []) === 7);
    check('customer view still hides employee_id', !array_key_exists('employee_id', (http('GET', '/appointments', null, auth($customerToken))['json']['data']['appointments'][0] ?? ['employee_id' => 1])));

    // ============================================================ admin: deactivate, delete
    echo "\nAdmin: Mitarbeiter deaktivieren und löschen\n";

    $r = http('POST', "/admin/employees/{$empA}/deactivate", null, auth($adminToken));
    checkError('deactivate with upcoming appointments → 409', $r, 409, ['is_active']);
    check('message says how many appointments are open', strpos($r['json']['message'] ?? '', 'noch 2 anstehende Termine') !== false, $r['json']['message'] ?? '');
    checkError('delete employee with appointments → 409', http('DELETE', "/admin/employees/{$empA}", null, auth($adminToken)), 409);
    check('employee still exists', (int) $db->query("SELECT COUNT(*) FROM employees WHERE id = {$empA}")->fetchColumn() === 1);

    $empC = (int) (http('POST', '/admin/employees', $empBody('c'), auth($adminToken))['json']['data']['employee']['id'] ?? 0);
    $r = http('POST', "/admin/employees/{$empC}/deactivate", null, auth($adminToken));
    check('deactivate employee without appointments → 200', $r['status'] === 200 && ($r['json']['data']['employee']['is_active'] ?? true) === false);
    check('inactive employee not in the default list', !in_array($empC, array_column(http('GET', '/admin/employees', null, auth($adminToken))['json']['data']['employees'] ?? [], 'id'), true));
    check('…but in ?status=inactive and ?status=all', in_array($empC, array_column(http('GET', '/admin/employees?status=inactive', null, auth($adminToken))['json']['data']['employees'] ?? [], 'id'), true)
        && in_array($empC, array_column(http('GET', '/admin/employees?status=all', null, auth($adminToken))['json']['data']['employees'] ?? [], 'id'), true));
    checkError('inactive employee cannot be booked → 422', $book('16:00', '17:00', $empC), 422, ['employee_id']);
    check('activate again → 200', (http('POST', "/admin/employees/{$empC}/activate", null, auth($adminToken))['json']['data']['employee']['is_active'] ?? false) === true);
    check('delete employee without appointments → 200', http('DELETE', "/admin/employees/{$empC}", null, auth($adminToken))['status'] === 200);
    checkError('deleted employee → 404', http('GET', "/admin/employees/{$empC}", null, auth($adminToken)), 404);

    // Employee with an own login: deactivating locks the login, activating unlocks it.
    $loginToken = register('emp-login')['json']['data']['token'] ?? '';
    $db->exec("UPDATE users SET role = 'employee' WHERE email = " . $db->quote(email('emp-login')));
    $empD = (int) (http('POST', '/admin/employees', $empBody('d'), auth($adminToken))['json']['data']['employee']['id'] ?? 0);
    $db->exec("UPDATE employees SET user_id = (SELECT id FROM users WHERE email = " . $db->quote(email('emp-login')) . ") WHERE id = {$empD}");
    check('employee login works', http('GET', '/auth/me', null, auth($loginToken))['status'] === 200);
    http('POST', "/admin/employees/{$empD}/deactivate", null, auth($adminToken));
    checkError('deactivated employee\'s login is rejected → 401', http('GET', '/auth/me', null, auth($loginToken)), 401);
    http('POST', "/admin/employees/{$empD}/activate", null, auth($adminToken));
    check('activated again → login works', http('GET', '/auth/me', null, auth($loginToken))['status'] === 200);
    checkError('employee with login cannot be deleted → 409', http('DELETE', "/admin/employees/{$empD}", null, auth($adminToken)), 409);

    // ============================================================ admin: catalog editor
    echo "\nAdmin: Leistungen, Fragen, Antwortoptionen\n";

    foreach ([['GET', '/admin/services'], ['POST', '/admin/services'], ['PUT', '/admin/services/order'], ['GET', '/admin/services/1'],
              ['PUT', '/admin/services/1'], ['DELETE', '/admin/services/1'], ['POST', '/admin/services/1/deactivate'],
              ['POST', '/admin/services/1/questions'], ['PUT', '/admin/questions/1'], ['DELETE', '/admin/questions/1'],
              ['POST', '/admin/questions/1/options'], ['PUT', '/admin/options/1'], ['DELETE', '/admin/options/1'],
              ['POST', '/admin/options/1/deactivate'], ['GET', '/admin/conversations']] as [$m, $p]) {
        checkError("{$m} {$p} without token → 401", http($m, $p, $m === 'GET' ? null : []), 401);
        checkError("{$m} {$p} as customer → 403", http($m, $p, $m === 'GET' ? null : [], auth($customerToken)), 403);
        checkError("{$m} {$p} as employee → 403", http($m, $p, $m === 'GET' ? null : [], auth($employeeToken)), 403);
    }
    check('nothing was deleted by the refused calls', (int) $db->query('SELECT COUNT(*) FROM services WHERE id = 1')->fetchColumn() === 1);

    $r = http('GET', '/admin/services', null, auth($adminToken));
    $all = $r['json']['data']['services'] ?? [];
    $originalOrder = array_column($all, 'id');
    check('admin service list: all services with usage counts and icon list', $r['status'] === 200 && count($all) >= 16
        && isset($all[0]['request_count'], $all[0]['question_count'], $all[0]['is_active']) && in_array('construction', $r['json']['data']['icons'] ?? [], true));
    $spachtel = array_values(array_filter($all, static fn($s) => $s['id'] === 5))[0] ?? [];
    check('usage count of a service used by requests', ($spachtel['request_count'] ?? 0) >= 1);

    // Malerarbeiten / Streichen: refused by the API …
    $svc = static fn(array $extra = []) => $extra + ['name' => "APITest Fugenarbeiten {$runId}", 'icon' => 'construction', 'short_description' => 'Fugen erneuern.', 'description' => "Silikon- und Acrylfugen.\nIn Bad und Küche.", 'is_active' => false];
    checkError('service "Malerarbeiten" → 422', http('POST', '/admin/services', $svc(['name' => 'Malerarbeiten']), auth($adminToken)), 422, ['name']);
    checkError('service "Fassade streichen" → 422', http('POST', '/admin/services', $svc(['name' => 'Fassade STREICHEN']), auth($adminToken)), 422, ['name']);
    checkError('painting in the description → 422', http('POST', '/admin/services', $svc(['description' => 'Wir sind auch Maler.']), auth($adminToken)), 422, ['description']);
    checkError('painting in the short description → 422', http('POST', '/admin/services', $svc(['short_description' => 'Anstreicher']), auth($adminToken)), 422, ['short_description']);
    checkError('painting in the slug → 422', http('POST', '/admin/services', $svc(['slug' => 'maler-service']), auth($adminToken)), 422, ['slug']);
    checkError('unknown icon, bad slug, short name → 422', http('POST', '/admin/services', $svc(['name' => 'X', 'icon' => 'rocket', 'slug' => 'Mit Leerzeichen']), auth($adminToken)), 422, ['name', 'icon', 'slug']);
    checkError('is_active must be a boolean → 422', http('POST', '/admin/services', $svc(['is_active' => 'ja']), auth($adminToken)), 422, ['is_active']);
    check('no service was created by the refused calls', (int) $db->query("SELECT COUNT(*) FROM services WHERE name LIKE '%maler%' OR name LIKE '%streich%' OR name LIKE 'APITest%'")->fetchColumn() === 0);

    // … and by the database itself (CHECK constraints), even for direct SQL.
    $dbRefuses = static function (string $sql) use ($db): bool {
        try {
            $db->exec($sql);
            return false;
        } catch (PDOException $e) {
            return (int) ($e->errorInfo[1] ?? 0) === 3819;
        }
    };
    check('DB refuses a service named Maler…', $dbRefuses("INSERT INTO services (name, slug) VALUES ('Malerbetrieb APITest', 'apitest-x')"));
    check('DB refuses "streichen" in a slug', $dbRefuses("INSERT INTO services (name, slug) VALUES ('APITest Wand', 'apitest-streichen')"));
    check('DB refuses painting in a description (any case)', $dbRefuses("UPDATE services SET description = 'Wir STREICHEN auch' WHERE id = 1"));
    check('DB refuses painting in a question label', $dbRefuses("UPDATE questions SET label = 'Soll gestrichen oder gemalert werden?' WHERE id = 1"));
    check('DB refuses painting in a help text', $dbRefuses("UPDATE questions SET help_text = 'Anstreicher kommen später' WHERE id = 1"));
    check('DB refuses painting in an option label and value', $dbRefuses("UPDATE question_options SET label = 'Malerarbeiten' WHERE id = 1") && $dbRefuses("UPDATE question_options SET value = 'streichen' WHERE id = 1"));
    check('catalog unchanged by the refused statements', (int) $db->query("SELECT COUNT(*) FROM services WHERE description LIKE '%streich%'")->fetchColumn() === 0);

    $r = http('POST', '/admin/services', $svc(), auth($adminToken));
    $s = $r['json']['data']['service'] ?? [];
    $sid = (int) ($s['id'] ?? 0);
    check('create service → 201, slug from the name, inactive, at the end', $r['status'] === 201 && ($s['slug'] ?? '') === "apitest-fugenarbeiten-{$runId}"
        && ($s['is_active'] ?? true) === false && ($s['questions'] ?? null) === [] && ($s['sort_order'] ?? 0) > max(array_column($all, 'sort_order')), substr($r['raw'], 0, 300));
    checkError('same slug again → 409', http('POST', '/admin/services', $svc(['name' => "APITest Fugenarbeiten {$runId}"]), auth($adminToken)), 409, ['slug']);
    check('inactive service hidden from the public catalog', !in_array($sid, array_column(http('GET', '/services')['json']['data']['services'] ?? [], 'id'), true));
    checkError('…and its form → 404', http('GET', "/services/{$sid}/questions"), 404);
    $r = http('PUT', "/admin/services/{$sid}", $svc(['name' => "APITest Fugen- und Silikonarbeiten {$runId}", 'icon' => 'bathtub']), auth($adminToken));
    check('edit service → 200, slug stays', $r['status'] === 200 && ($r['json']['data']['service']['slug'] ?? '') === "apitest-fugenarbeiten-{$runId}" && ($r['json']['data']['service']['icon'] ?? '') === 'bathtub');
    checkError('edit with painting → 422', http('PUT', "/admin/services/{$sid}", $svc(['name' => 'APITest Malerei']), auth($adminToken)), 422, ['name']);
    checkError('edit unknown service → 404', http('PUT', '/admin/services/999999', $svc(), auth($adminToken)), 404);

    // Questions
    $qBody = static fn(array $extra = []) => $extra + ['label' => 'Fugenlänge', 'field_type' => 'number', 'category' => 'menge', 'unit' => 'm', 'min_value' => 1, 'max_value' => 500, 'is_required' => true, 'help_text' => 'Ungefähr reicht.'];
    $r = http('POST', "/admin/services/{$sid}/questions", $qBody(), auth($adminToken));
    $qNum = $r['json']['data']['question'] ?? [];
    check('create number question → 201 with unit label', $r['status'] === 201 && ($qNum['unit_label'] ?? '') === 'm' && (float) ($qNum['min_value'] ?? 0) === 1.0 && ($qNum['is_required'] ?? false) === true, substr($r['raw'], 0, 300));
    $qNum = (int) ($qNum['id'] ?? 0);
    checkError('unit on a text question → 422', http('POST', "/admin/services/{$sid}/questions", $qBody(['field_type' => 'text', 'min_value' => null, 'max_value' => null]), auth($adminToken)), 422, ['unit']);
    checkError('min greater than max → 422', http('POST', "/admin/services/{$sid}/questions", $qBody(['min_value' => 10, 'max_value' => 5]), auth($adminToken)), 422, ['max_value']);
    checkError('unknown field type and category → 422', http('POST', "/admin/services/{$sid}/questions", $qBody(['field_type' => 'slider', 'category' => 'x']), auth($adminToken)), 422, ['field_type', 'category']);
    checkError('painting in a question label → 422', http('POST', "/admin/services/{$sid}/questions", $qBody(['label' => 'Wände streichen?']), auth($adminToken)), 422, ['label']);
    checkError('painting in help text and placeholder → 422', http('POST', "/admin/services/{$sid}/questions", $qBody(['help_text' => 'Kein Maler', 'placeholder' => 'Anstreicher']), auth($adminToken)), 422, ['help_text', 'placeholder']);
    checkError('is_required must be a boolean → 422', http('POST', "/admin/services/{$sid}/questions", $qBody(['is_required' => 1]), auth($adminToken)), 422, ['is_required']);
    checkError('question for an unknown service → 404', http('POST', '/admin/services/999999/questions', $qBody(), auth($adminToken)), 404);

    $r = http('POST', "/admin/services/{$sid}/questions", ['label' => 'Welche Fugen?', 'field_type' => 'single_choice', 'is_required' => true], auth($adminToken));
    $qChoice = (int) ($r['json']['data']['question']['id'] ?? 0);
    check('create choice question → 201', $r['status'] === 201 && ($r['json']['data']['question']['options'] ?? null) === []);
    $opt = static fn(int $qid, array $body) => http('POST', "/admin/questions/{$qid}/options", $body, auth($adminToken));
    $r = $opt($qChoice, ['label' => 'Silikon (Bad & Küche)']);
    $o1 = $r['json']['data']['option'] ?? [];
    check('create option → value generated from the label', $r['status'] === 201 && ($o1['value'] ?? '') === 'silikon_bad_kueche', json_encode($o1));
    $o1 = (int) ($o1['id'] ?? 0);
    $r = $opt($qChoice, ['label' => 'Silikon (Bad & Küche)']);
    check('same label twice → unique value with suffix', ($r['json']['data']['option']['value'] ?? '') === 'silikon_bad_kueche_2');
    $o2 = (int) ($r['json']['data']['option']['id'] ?? 0);
    $o3 = (int) ($opt($qChoice, ['label' => 'Acryl', 'value' => 'acryl'])['json']['data']['option']['id'] ?? 0);
    checkError('explicit value already taken → 409', $opt($qChoice, ['label' => 'Acryl 2', 'value' => 'acryl']), 409, ['value']);
    checkError('painting in an option → 422', $opt($qChoice, ['label' => 'Anstreichen', 'value' => 'maler']), 422, ['label', 'value']);
    checkError('options only for choice questions → 409', $opt($qNum, ['label' => 'Egal']), 409, ['question_id']);
    $r = http('PUT', "/admin/options/{$o2}", ['label' => 'Silikon (Fenster)'], auth($adminToken));
    check('edit option label → value stays', $r['status'] === 200 && ($r['json']['data']['option']['label'] ?? '') === 'Silikon (Fenster)' && ($r['json']['data']['option']['value'] ?? '') === 'silikon_bad_kueche_2');
    checkError('edit option with painting → 422', http('PUT', "/admin/options/{$o2}", ['label' => 'Malerfugen'], auth($adminToken)), 422, ['label']);

    // Order
    $r = http('PUT', "/admin/services/{$sid}/questions/order", ['ids' => [$qChoice, $qNum]], auth($adminToken));
    check('reorder questions → choice question first', $r['status'] === 200 && array_column($r['json']['data']['service']['questions'] ?? [], 'id') === [$qChoice, $qNum]);
    checkError('reorder with a missing id → 422', http('PUT', "/admin/services/{$sid}/questions/order", ['ids' => [$qChoice]], auth($adminToken)), 422, ['ids']);
    checkError('reorder with a duplicate → 422', http('PUT', "/admin/services/{$sid}/questions/order", ['ids' => [$qChoice, $qChoice]], auth($adminToken)), 422, ['ids']);
    checkError('reorder with a foreign id → 422', http('PUT', "/admin/services/{$sid}/questions/order", ['ids' => [$qChoice, 1]], auth($adminToken)), 422, ['ids']);
    checkError('reorder with non-numbers → 422', http('PUT', "/admin/services/{$sid}/questions/order", ['ids' => ['a', 'b']], auth($adminToken)), 422, ['ids']);
    $r = http('PUT', "/admin/questions/{$qChoice}/options/order", ['ids' => [$o3, $o1, $o2]], auth($adminToken));
    check('reorder options', array_column($r['json']['data']['question']['options'] ?? [], 'id') === [$o3, $o1, $o2]);

    // Activate: the service appears in the public catalog with its form in the new order.
    check('activate service → 200', (http('POST', "/admin/services/{$sid}/activate", null, auth($adminToken))['json']['data']['service']['is_active'] ?? false) === true);
    $public = http('GET', "/services/{$sid}/questions")['json']['data']['questions'] ?? [];
    check('public form: questions and options in the admin order', array_column($public, 'id') === [$qChoice, $qNum] && array_column($public[0]['options'] ?? [], 'id') === [$o3, $o1, $o2]);
    $newOrder = array_merge([$sid], array_values(array_diff($originalOrder, [$sid])));
    $r = http('PUT', '/admin/services/order', ['ids' => $newOrder], auth($adminToken));
    check('reorder services → new service first in the public catalog', $r['status'] === 200 && ((http('GET', '/services')['json']['data']['services'][0]['id'] ?? 0) === $sid));
    checkError('service order without all services → 422', http('PUT', '/admin/services/order', ['ids' => [$sid]], auth($adminToken)), 422, ['ids']);
    http('PUT', '/admin/services/order', ['ids' => array_merge(array_values(array_diff($originalOrder, [$sid])), [$sid])], auth($adminToken));
    check('original catalog order restored', array_column(http('GET', '/admin/services', null, auth($adminToken))['json']['data']['services'] ?? [], 'id') === array_merge(array_values(array_diff($originalOrder, [$sid])), [$sid]));

    // In use: deactivate instead of delete.
    $r = http('POST', '/requests', $base + ['services' => [['service_id' => $sid, 'answers' => $answerAll($public)]]], auth($customerToken));
    $useId = (int) ($r['json']['data']['request']['id'] ?? 0);
    check('customer requests the new service', $r['status'] === 201, substr($r['raw'], 0, 300));
    $detail = http('GET', "/admin/services/{$sid}", null, auth($adminToken))['json']['data']['service'] ?? [];
    check('usage counts: service, question, chosen option', ($detail['request_count'] ?? 0) === 1 && ($detail['questions'][0]['answer_count'] ?? 0) === 1
        && ($detail['questions'][0]['options'][0]['answer_count'] ?? 0) === 1 && ($detail['questions'][0]['options'][1]['answer_count'] ?? 1) === 0);
    checkError('delete a used service → 409', http('DELETE', "/admin/services/{$sid}", null, auth($adminToken)), 409);
    checkError('delete an answered question → 409', http('DELETE', "/admin/questions/{$qNum}", null, auth($adminToken)), 409);
    checkError('delete a chosen option → 409', http('DELETE', "/admin/options/{$o3}", null, auth($adminToken)), 409);
    checkError('change the field type of an answered question → 409', http('PUT', "/admin/questions/{$qNum}", $qBody(['field_type' => 'text', 'unit' => null, 'min_value' => null, 'max_value' => null]), auth($adminToken)), 409, ['field_type']);
    $r = http('PUT', "/admin/questions/{$qNum}", $qBody(['label' => 'Fugenlänge gesamt', 'max_value' => 800, 'is_required' => false]), auth($adminToken));
    check('edit an answered question (same type) → 200', $r['status'] === 200 && ($r['json']['data']['question']['label'] ?? '') === 'Fugenlänge gesamt' && (float) ($r['json']['data']['question']['max_value'] ?? 0) === 800.0);
    check('delete an unused option → 200', http('DELETE', "/admin/options/{$o2}", null, auth($adminToken))['status'] === 200);
    check('the service still exists', (int) $db->query("SELECT COUNT(*) FROM services WHERE id = {$sid}")->fetchColumn() === 1);

    check('deactivate option → hidden from the form', http('POST', "/admin/options/{$o1}/deactivate", null, auth($adminToken))['status'] === 200
        && array_column(http('GET', "/services/{$sid}/questions")['json']['data']['questions'][0]['options'] ?? [], 'id') === [$o3]);
    http('POST', "/admin/options/{$o3}/deactivate", null, auth($adminToken));
    check('choice question without active options disappears from the form', array_column(http('GET', "/services/{$sid}/questions")['json']['data']['questions'] ?? [], 'id') === [$qNum]);
    check('deactivate question → 200, form empty', http('POST', "/admin/questions/{$qNum}/deactivate", null, auth($adminToken))['status'] === 200
        && (http('GET', "/services/{$sid}/questions")['json']['data']['questions'] ?? [1]) === []);
    check('the old request still shows its answers', count(http('GET', "/requests/{$useId}", null, auth($customerToken))['json']['data']['request']['services'][0]['answers'] ?? []) === 2);
    check('deactivate service → 200', (http('POST', "/admin/services/{$sid}/deactivate", null, auth($adminToken))['json']['data']['service']['is_active'] ?? true) === false);
    check('new requests for the inactive service → 422', http('POST', '/requests', $base + ['services' => [['service_id' => $sid, 'answers' => []]]], auth($customerToken))['status'] === 422);
    check('inactive service still listed for the admin', in_array($sid, array_column(http('GET', '/admin/services', null, auth($adminToken))['json']['data']['services'] ?? [], 'id'), true));

    $r = http('POST', '/admin/services', $svc(['name' => "APITest Unbenutzt {$runId}"]), auth($adminToken));
    $unused = (int) ($r['json']['data']['service']['id'] ?? 0);
    $uq = (int) (http('POST', "/admin/services/{$unused}/questions", ['label' => 'Ja/Nein', 'field_type' => 'boolean'], auth($adminToken))['json']['data']['question']['id'] ?? 0);
    check('change the type of an unanswered question → 200', (http('PUT', "/admin/questions/{$uq}", ['label' => 'Datum', 'field_type' => 'date'], auth($adminToken))['json']['data']['question']['field_type'] ?? '') === 'date');
    check('delete an unused question → 200', http('DELETE', "/admin/questions/{$uq}", null, auth($adminToken))['status'] === 200);
    http('POST', "/admin/services/{$unused}/questions", ['label' => 'Notiz', 'field_type' => 'text'], auth($adminToken));
    check('delete an unused service → 200, questions removed too', http('DELETE', "/admin/services/{$unused}", null, auth($adminToken))['status'] === 200
        && (int) $db->query("SELECT COUNT(*) FROM questions WHERE service_id = {$unused}")->fetchColumn() === 0);
    checkError('deleted service → 404', http('GET', "/admin/services/{$unused}", null, auth($adminToken)), 404);

    // ============================================================ admin: chat inbox
    echo "\nAdmin: Nachrichten\n";

    // The second test customer: the first one used up the chat rate limit in the chat tests above.
    $chatReq = (int) (http('POST', '/requests', $base + ['services' => [['service_id' => 5, 'answers' => $answerAll($q5)]]], auth($otherToken))['json']['data']['request']['id'] ?? 0);
    http('POST', "/requests/{$chatReq}/messages", ['body' => 'Wann können Sie kommen?'], auth($otherToken));
    http('POST', "/requests/{$chatReq}/messages", ['body' => str_repeat('Lange Nachricht ', 20)], auth($otherToken));
    $r = http('GET', '/admin/conversations', null, auth($adminToken));
    $conv = $r['json']['data']['conversations'] ?? [];
    $first = $conv[0] ?? [];
    check('inbox: newest conversation first with 2 unread', $r['status'] === 200 && ($first['request_id'] ?? 0) === $chatReq && ($first['unread'] ?? 0) === 2
        && ($first['last_from_customer'] ?? false) === true && ($first['customer_name'] ?? '') === 'Test Nutzer', json_encode($first));
    check('inbox: last message shortened to 140 characters', mb_strlen($first['last_body'] ?? '') === 141 && substr($first['last_body'] ?? '', -3) === '…');
    check('inbox: total unread counts customer messages only', ($r['json']['data']['unread_total'] ?? -1) === $dbCount("SELECT COUNT(*) FROM messages m JOIN users s ON s.id = m.sender_id WHERE m.read_at IS NULL AND s.role = 'customer'"));
    check('filter=unread lists it', in_array($chatReq, array_column(http('GET', '/admin/conversations?filter=unread', null, auth($adminToken))['json']['data']['conversations'] ?? [], 'request_id'), true));
    checkError('unknown filter → 422', http('GET', '/admin/conversations?filter=egal', null, auth($adminToken)), 422, ['filter']);
    $r = http('GET', "/requests/{$chatReq}/messages", null, auth($adminToken));
    check('admin reads the chat (both messages, not own)', count($r['json']['data']['messages'] ?? []) === 2 && ($r['json']['data']['messages'][0]['is_own'] ?? true) === false);
    check('…which marks them read', !in_array($chatReq, array_column(http('GET', '/admin/conversations?filter=unread', null, auth($adminToken))['json']['data']['conversations'] ?? [], 'request_id'), true));
    $r = http('POST', "/requests/{$chatReq}/messages", ['body' => 'Am Dienstag ab 8 Uhr.'], auth($adminToken));
    check('admin replies → 201, own message', $r['status'] === 201 && ($r['json']['data']['message']['is_own'] ?? false) === true && ($r['json']['data']['message']['sender_name'] ?? '') === 'BROVIAL');
    $first = http('GET', '/admin/conversations', null, auth($adminToken))['json']['data']['conversations'][0] ?? [];
    check('inbox shows the reply as last message, 0 unread', ($first['last_from_customer'] ?? true) === false && ($first['unread'] ?? 1) === 0 && ($first['last_body'] ?? '') === 'Am Dienstag ab 8 Uhr.');
    check('customer notified about the reply', $dbCount("SELECT COUNT(*) FROM notifications WHERE type = 'message' AND link = '/anfragen/{$chatReq}/chat'") >= 1);
    $r = http('GET', "/requests/{$chatReq}/messages", null, auth($otherToken));
    check('customer sees the reply from BROVIAL; own messages marked read by the admin', ($r['json']['data']['messages'][2]['sender_name'] ?? '') === 'BROVIAL' && ($r['json']['data']['messages'][0]['is_read'] ?? false) === true);

    // ============================================================ Stornorechnung
    echo "\nStornorechnung\n";

    $s2 = http('GET', "/admin/invoices/{$storno2['id']}", null, auth($adminToken))['json']['data']['invoice'] ?? [];
    $o2 = http('GET', "/admin/invoices/{$inv2['id']}", null, auth($adminToken))['json']['data']['invoice'] ?? [];
    check('storno has its own next number and references the original', (int) substr($s2['invoice_number'] ?? '', 8) === (int) substr($inv2['invoice_number'] ?? '', 8) + 1
        && ($s2['cancels_invoice_id'] ?? 0) === $inv2['id'] && ($s2['cancels_number'] ?? '') === $inv2['invoice_number'], json_encode($s2));
    check('original points to its storno', ($o2['status'] ?? '') === 'storniert' && ($o2['cancelled_by_id'] ?? 0) === $s2['id'] && ($o2['cancelled_by_number'] ?? '') === $s2['invoice_number']);
    check('storno amounts negative: net -110.00, VAT -20.90, gross -130.90', ($s2['net_total'] ?? '') === '-110.00' && ($s2['vat_amount'] ?? '') === '-20.90' && ($s2['gross_total'] ?? '') === '-130.90');
    check('storno lines: quantity -2, same unit price, total -110.00', (float) ($s2['items'][0]['quantity'] ?? 0) === -2.0 && ($s2['items'][0]['unit_price'] ?? '') === '55.00' && ($s2['items'][0]['total'] ?? '') === '-110.00');
    check('storno dated today, same service date, no offer link', ($s2['issue_date'] ?? '') === $today && ($s2['service_date'] ?? '') === $o2['service_date'] && array_key_exists('offer_id', $s2) && $s2['offer_id'] === null);
    $r = http('GET', "/invoices/{$s2['id']}/pdf", null, auth($customerToken));
    $spdf = $r['raw'];
    check('customer downloads the storno PDF, named Stornorechnung-…', $r['status'] === 200 && strpos($r['headers']['content-disposition'] ?? '', "filename=\"Stornorechnung-{$s2['invoice_number']}.pdf\"") !== false);
    check('storno PDF: title, reference, negative total, "nicht mehr zahlen"', strpos($spdf, "Stornorechnung {$s2['invoice_number']}") !== false && strpos($spdf, 'Storno zu Rechnung') !== false
        && strpos($spdf, $inv2['invoice_number']) !== false && strpos($spdf, '-130,90') !== false && strpos($spdf, 'nicht mehr') !== false && strpos($spdf, 'Umsatzsteuer 19 %') !== false);
    checkError('cancel the cancelled invoice again → 409', http('POST', "/admin/invoices/{$inv2['id']}/cancel", null, auth($adminToken)), 409);
    checkError('cancel a Stornorechnung → 409', http('POST', "/admin/invoices/{$s2['id']}/cancel", null, auth($adminToken)), 409);
    checkError('mark a Stornorechnung paid → 409', http('POST', "/admin/invoices/{$s2['id']}/paid", null, auth($adminToken)), 409);
    checkError('mark a cancelled invoice paid → 409', http('POST', "/admin/invoices/{$inv2['id']}/paid", null, auth($adminToken)), 409);
    checkError('customer cannot cancel → 403', http('POST', "/admin/invoices/{$inv1['id']}/cancel", null, auth($customerToken)), 403);
    checkError('cancel unknown invoice → 404', http('POST', '/admin/invoices/999999/cancel', null, auth($adminToken)), 404);

    // A paid invoice with discount: storno with refund text, revenue goes down.
    $r = http('POST', '/admin/invoices', ['request_id' => $calId, 'items' => [['description' => 'Fugen erneuern', 'quantity' => 2, 'unit' => 'std', 'unit_price' => 55]], 'discount_percent' => 10], auth($adminToken));
    $inv3 = $r['json']['data']['invoice'] ?? [];
    check('invoice with 10 % discount: gross 117.81', ($inv3['gross_total'] ?? '') === '117.81' && ($inv3['discount_amount'] ?? '') === '11.00');
    http('POST', "/admin/invoices/{$inv3['id']}/paid", null, auth($adminToken));
    $revenueBefore = \Brovial\Helpers\Money::fromDecimal(http('GET', '/admin/dashboard', null, auth($adminToken))['json']['data']['dashboard']['revenue']['month_net'] ?? '0');
    checkError('reason over 500 characters → 422', http('POST', "/admin/invoices/{$inv3['id']}/cancel", ['reason' => str_repeat('x', 501)], auth($adminToken)), 422, ['reason']);
    $r = http('POST', "/admin/invoices/{$inv3['id']}/cancel", ['reason' => 'Doppelt berechnet.'], auth($adminToken));
    $s3 = $r['json']['data']['storno'] ?? [];
    check('cancel a paid invoice → 201 with Stornorechnung', $r['status'] === 201 && ($s3['gross_total'] ?? '') === '-117.81' && ($s3['discount_amount'] ?? '') === '-11.00' && ($s3['cancel_reason'] ?? '') === 'Doppelt berechnet.'
        && strpos($r['json']['message'] ?? '', "Stornorechnung {$s3['invoice_number']} erstellt") !== false, substr($r['raw'], 0, 300));
    $revenueAfter = \Brovial\Helpers\Money::fromDecimal(http('GET', '/admin/dashboard', null, auth($adminToken))['json']['data']['dashboard']['revenue']['month_net'] ?? '0');
    check('revenue this month drops by the cancelled net amount (99.00)', $revenueBefore - $revenueAfter === 9900, "{$revenueBefore} → {$revenueAfter}");
    $spdf = http('GET', "/invoices/{$s3['id']}/pdf", null, auth($adminToken))['raw'];
    check('storno PDF of a paid invoice: reason and refund note', strpos($spdf, 'Grund: Doppelt berechnet.') !== false && strpos($spdf, 'erstatten') !== false && strpos($spdf, 'Rabatt 10 %') !== false && strpos($spdf, '-117,81') !== false);
    check('customer notified with a link to the storno', $dbCount("SELECT COUNT(*) FROM notifications WHERE type = 'invoice_cancelled' AND link = '/rechnungen/{$s3['id']}'") === 1);
    $list = http('GET', '/invoices', null, auth($customerToken))['json']['data']['invoices'] ?? [];
    $byId = array_column($list, null, 'id');
    check('customer list: storno with reference, original marked', ($byId[$s3['id']]['status'] ?? '') === 'storno' && ($byId[$s3['id']]['cancels_number'] ?? '') === $inv3['invoice_number']
        && ($byId[$inv3['id']]['cancelled_by_number'] ?? '') === $s3['invoice_number']);
    $stornoIds = array_column(http('GET', '/admin/invoices?status=storno', null, auth($adminToken))['json']['data']['invoices'] ?? [], 'id');
    check('admin filter status=storno', in_array($s2['id'], $stornoIds, true) && in_array($s3['id'], $stornoIds, true));
    $reqInvoices = http('GET', "/admin/requests/{$calId}", null, auth($adminToken))['json']['data']['request']['invoices'] ?? [];
    check('admin request detail lists invoice and storno', count($reqInvoices) === 2 && in_array('storno', array_column($reqInvoices, 'status'), true));
    check('DB refuses an invoice line with quantity 0', $dbRefuses("INSERT INTO invoice_items (invoice_id, description, quantity) VALUES ({$inv1['id']}, 'APITest', 0)"));

    // ============================================================ ratings
    echo "\nBewertungen\n";

    $r = http('GET', "/requests/{$newId}", null, auth($customerToken));
    check('completed request: can_review, no review yet', ($r['json']['data']['request']['can_review'] ?? false) === true && array_key_exists('review', $r['json']['data']['request'] ?? []) && $r['json']['data']['request']['review'] === null);
    check('open request: cannot review', (http('GET', "/requests/{$calId}", null, auth($customerToken))['json']['data']['request']['can_review'] ?? true) === false);
    $review = static fn(int $id, $body, string $token) => http('POST', "/requests/{$id}/review", $body, auth($token));
    checkError('review without token → 401', http('POST', "/requests/{$newId}/review", ['rating' => 5]), 401);
    checkError('admin cannot review → 403', $review($newId, ['rating' => 5], $adminToken), 403);
    checkError('employee cannot review → 403', $review($newId, ['rating' => 5], $employeeToken), 403);
    checkError("other customer's request → 404", $review($newId, ['rating' => 5], $otherToken), 404);
    checkError('request not completed → 409', $review($calId, ['rating' => 5], $customerToken), 409);
    foreach ([0, 6, '5', 4.5, null] as $bad) {
        checkError('rating ' . json_encode($bad) . ' → 422', $review($newId, ['rating' => $bad], $customerToken), 422, ['rating']);
    }
    checkError('comment over 2000 characters → 422', $review($newId, ['rating' => 5, 'comment' => str_repeat('x', 2001)], $customerToken), 422, ['comment']);
    $r = $review($newId, ['rating' => 4, 'comment' => "Pünktlich und sauber.\nGerne wieder."], $customerToken);
    check('customer rates the completed job → 201', $r['status'] === 201 && ($r['json']['data']['review']['rating'] ?? 0) === 4 && ($r['json']['data']['review']['comment'] ?? '') === "Pünktlich und sauber.\nGerne wieder.");
    checkError('second review for the same request → 409', $review($newId, ['rating' => 1], $customerToken), 409);
    $r = http('GET', "/requests/{$newId}", null, auth($customerToken));
    check('request shows the review, can_review false', ($r['json']['data']['request']['review']['rating'] ?? 0) === 4 && ($r['json']['data']['request']['can_review'] ?? true) === false);
    check('admins notified about the review', $dbCount("SELECT COUNT(*) FROM notifications WHERE type = 'review_created' AND title LIKE '%★★★★☆%'") >= 1);
    $r = http('GET', '/admin/reviews', null, auth($adminToken));
    $summary = $r['json']['data']['summary'] ?? [];
    check('admin review list with customer and request', $r['status'] === 200 && ($r['json']['data']['reviews'][0]['request_id'] ?? 0) === $newId && ($r['json']['data']['reviews'][0]['customer_name'] ?? '') === 'Test Nutzer');
    check('summary: count, average, distribution', ($summary['count'] ?? 0) === $dbCount('SELECT COUNT(*) FROM reviews') && ($summary['distribution']['4'] ?? 0) >= 1 && is_numeric($summary['average'] ?? null));
    check('filter rating=4 lists it, rating=1 does not', in_array($newId, array_column(http('GET', '/admin/reviews?rating=4', null, auth($adminToken))['json']['data']['reviews'] ?? [], 'request_id'), true)
        && !in_array($newId, array_column(http('GET', '/admin/reviews?rating=1', null, auth($adminToken))['json']['data']['reviews'] ?? [], 'request_id'), true));
    checkError('filter rating=6 → 422', http('GET', '/admin/reviews?rating=6', null, auth($adminToken)), 422, ['rating']);
    checkError('customer on admin reviews → 403', http('GET', '/admin/reviews', null, auth($customerToken)), 403);
    check('admin request detail shows the review', (http('GET', "/admin/requests/{$newId}", null, auth($adminToken))['json']['data']['request']['review']['rating'] ?? 0) === 4);
    check('dashboard has the rating summary', isset(http('GET', '/admin/dashboard', null, auth($adminToken))['json']['data']['dashboard']['reviews']['count']));
    check('DB refuses 6 stars', $dbRefuses("UPDATE reviews SET rating = 6 WHERE request_id = {$newId}"));

    // ============================================================ portfolio (references)
    echo "\nReferenzen (Portfolio)\n";

    foreach ([['GET', '/admin/projects'], ['POST', '/admin/projects'], ['PUT', '/admin/projects/order'], ['GET', '/admin/projects/1'],
              ['PUT', '/admin/projects/1'], ['DELETE', '/admin/projects/1'], ['POST', '/admin/projects/1/publish'],
              ['POST', '/admin/projects/1/images'], ['PUT', '/admin/projects/1/images/1'], ['DELETE', '/admin/projects/1/images/1']] as [$m, $p]) {
        checkError("{$m} {$p} without token → 401", http($m, $p, $m === 'GET' ? null : []), 401);
        checkError("{$m} {$p} as customer → 403", http($m, $p, $m === 'GET' ? null : [], auth($customerToken)), 403);
        checkError("{$m} {$p} as employee → 403", http($m, $p, $m === 'GET' ? null : [], auth($employeeToken)), 403);
    }

    $proj = static fn(array $extra = []) => $extra + ['title' => "APITest Bad Sanierung {$runId}", 'description' => "Komplettes Bad, 8 m².\nFliesen bis zur Decke.", 'service_id' => 7, 'city' => 'Berlin', 'completed_on' => date('Y-m-d', strtotime('-30 days'))];
    checkError('project without title → 422', http('POST', '/admin/projects', $proj(['title' => ' ']), auth($adminToken)), 422, ['title']);
    checkError('painting in title / description → 422', http('POST', '/admin/projects', $proj(['title' => 'APITest Fassade streichen', 'description' => 'Malerarbeiten']), auth($adminToken)), 422, ['title', 'description']);
    checkError('completion date in the future → 422', http('POST', '/admin/projects', $proj(['completed_on' => date('Y-m-d', strtotime('+3 days'))]), auth($adminToken)), 422, ['completed_on']);
    checkError('unknown service → 422', http('POST', '/admin/projects', $proj(['service_id' => 999999]), auth($adminToken)), 422, ['service_id']);
    check('DB refuses painting in a project title', $dbRefuses("INSERT INTO projects (title) VALUES ('APITest Malerbetrieb')"));
    $r = http('POST', '/admin/projects', $proj(), auth($adminToken));
    $pr = $r['json']['data']['project'] ?? [];
    $pid = (int) ($pr['id'] ?? 0);
    check('create project → 201, unpublished, without photos, with service name', $r['status'] === 201 && ($pr['is_published'] ?? true) === false && ($pr['images'] ?? null) === [] && ($pr['service_name'] ?? '') === 'Badsanierung und Sanitär', substr($r['raw'], 0, 300));
    check('new project is first in the admin list', (http('GET', '/admin/projects', null, auth($adminToken))['json']['data']['projects'][0]['id'] ?? 0) === $pid);
    check('unpublished project hidden from the public list', !in_array($pid, array_column(http('GET', '/projects')['json']['data']['projects'] ?? [], 'id'), true));
    checkError('…and its public page → 404', http('GET', "/projects/{$pid}"), 404);
    checkError('publish without photos → 409', http('POST', "/admin/projects/{$pid}/publish", null, auth($adminToken)), 409, ['images']);

    // Photos: same checks as request uploads, plus resizing and a preview.
    $imgPath = "/admin/projects/{$pid}/images";
    checkError('PHP script renamed to .jpg → 415', upload($imgPath, $adminToken, 'foto.jpg', "<?php phpinfo(); ?>", 'image/jpeg'), 415);
    $gif = base64_decode('R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7');
    checkError('GIF → 415', upload($imgPath, $adminToken, 'bild.gif', $gif, 'image/gif'), 415);
    checkError('photo for an unknown project → 404', upload('/admin/projects/999999/images', $adminToken, 'a.jpg', $marked('jpeg'), 'image/jpeg'), 404);

    $big = imagecreatetruecolor(3000, 2000);
    imagefill($big, 0, 0, imagecolorallocate($big, 255, 196, 0));
    ob_start();
    imagejpeg($big, null, 80);
    $bigJpeg = (string) ob_get_clean();
    imagedestroy($big);
    $tiffGps = $gpsTiff(1);
    $bigGps = substr($bigJpeg, 0, 2) . "\xFF\xE1" . pack('n', 2 + 6 + strlen($tiffGps)) . "Exif\0\0" . $tiffGps . substr($bigJpeg, 2);
    check('fixture: 3000×2000 JPEG with GPS', isset($exifOf($bigGps)['GPS']['GPSLatitude']));
    $r = upload($imgPath, $adminToken, 'baustelle.jpg', $bigGps, 'image/jpeg');
    if ($r['status'] === 503) {
        check('server can process photos (GD loaded)', false, $r['json']['message'] ?? '');
    }
    $img1 = $r['json']['data']['image'] ?? [];
    check('upload → 201, scaled to 1920×1280', $r['status'] === 201 && ($img1['width'] ?? 0) === 1920 && ($img1['height'] ?? 0) === 1280, substr($r['raw'], 0, 300));
    $row = $db->query('SELECT file_path, thumb_path, file_size FROM project_images WHERE id = ' . (int) ($img1['id'] ?? 0))->fetch();
    $photoFile = \Brovial\Helpers\MediaStorage::portfolioAbsolutePath((string) ($row['file_path'] ?? 'x'));
    $thumbFile = \Brovial\Helpers\MediaStorage::portfolioAbsolutePath((string) ($row['thumb_path'] ?? 'x'));
    check('stored with random names outside the web root', preg_match('#^portfolio/p\d+/[a-f0-9]{32}\.jpg$#', (string) ($row['file_path'] ?? '')) === 1 && is_file($photoFile) && stripos((string) realpath($photoFile), (string) realpath('C:/xampp/htdocs')) !== 0);
    $storedPhoto = (string) @file_get_contents($photoFile);
    check('stored photo has no GPS / EXIF', !isset($exifOf($storedPhoto)['GPS']) && strpos($storedPhoto, "Exif\0\0") === false);
    $thumbInfo = @getimagesize($thumbFile);
    check('preview is at most 640 px wide', $thumbInfo !== false && $thumbInfo[0] === 640 && $thumbInfo[1] === 427, json_encode($thumbInfo));

    $r = upload($imgPath, $adminToken, 'detail.png', $marked('png'), 'image/png');
    $img2 = (int) ($r['json']['data']['image']['id'] ?? 0);
    check('PNG upload → 201 (small photos stay as they are)', $r['status'] === 201 && ($r['json']['data']['image']['width'] ?? 0) === 40);
    checkError('caption with painting → 422', http('PUT', "/admin/projects/{$pid}/images/{$img2}", ['caption' => 'Wand gestrichen und Malerarbeiten'], auth($adminToken)), 422, ['caption']);
    $r = http('PUT', "/admin/projects/{$pid}/images/{$img2}", ['caption' => 'Detail der Fuge'], auth($adminToken));
    check('caption saved', ($r['json']['data']['image']['caption'] ?? '') === 'Detail der Fuge');

    // Serving: drafts only for admins, published photos for everyone (cacheable).
    $photoUrl = "/projects/{$pid}/images/" . ($img1['id'] ?? 0);
    checkError('photo of a draft without login → 404', http('GET', $photoUrl), 404);
    checkError('photo of a draft for a customer → 404', http('GET', $photoUrl, null, auth($customerToken)), 404);
    $r = http('GET', $photoUrl, null, auth($adminToken));
    check('admin sees the draft photo (not cacheable)', $r['status'] === 200 && ($r['headers']['content-type'] ?? '') === 'image/jpeg' && strpos($r['headers']['cache-control'] ?? '', 'no-store') !== false && $r['raw'] === $storedPhoto);

    $r = http('PUT', "/admin/projects/{$pid}/images/order", ['ids' => [$img2, (int) ($img1['id'] ?? 0)]], auth($adminToken));
    check('reorder photos (first = cover)', array_column($r['json']['data']['project']['images'] ?? [], 'id') === [$img2, (int) ($img1['id'] ?? 0)]);
    checkError('photo order with a missing id → 422', http('PUT', "/admin/projects/{$pid}/images/order", ['ids' => [$img2]], auth($adminToken)), 422, ['ids']);

    $r = http('POST', "/admin/projects/{$pid}/publish", null, auth($adminToken));
    check('publish → 200', $r['status'] === 200 && ($r['json']['data']['project']['is_published'] ?? false) === true);
    $public = http('GET', '/projects');
    $mine = array_values(array_filter($public['json']['data']['projects'] ?? [], static fn($p) => $p['id'] === $pid))[0] ?? [];
    check('public list shows it with photo URLs, no file paths', ($mine['title'] ?? '') === "APITest Bad Sanierung {$runId}" && count($mine['images'] ?? []) === 2
        && ($mine['images'][0]['thumb_url'] ?? '') === "/projects/{$pid}/images/{$img2}?size=thumb" && strpos($public['raw'], 'portfolio/') === false);
    check('filter by service', in_array($pid, array_column(http('GET', '/projects?service_id=7')['json']['data']['projects'] ?? [], 'id'), true)
        && !in_array($pid, array_column(http('GET', '/projects?service_id=1')['json']['data']['projects'] ?? [], 'id'), true));
    check('public detail page → 200', (http('GET', "/projects/{$pid}")['json']['data']['project']['description'] ?? '') === "Komplettes Bad, 8 m².\nFliesen bis zur Decke.");
    $r = http('GET', $photoUrl);
    check('published photo for everyone, cacheable', $r['status'] === 200 && strpos($r['headers']['cache-control'] ?? '', 'public') !== false && ($r['headers']['x-content-type-options'] ?? '') === 'nosniff');
    $t = http('GET', $photoUrl . '?size=thumb');
    check('preview is smaller than the photo', $t['status'] === 200 && strlen($t['raw']) < strlen($r['raw']));
    checkError('photo of another project → 404', http('GET', "/projects/999999/images/{$img2}"), 404);

    // Limit: 20 photos per project (19 more rows, then one upload too many).
    $ins = $db->prepare('INSERT INTO project_images (project_id, file_path, thumb_path, mime_type, width, height, file_size, sort_order) VALUES (?, ?, ?, ?, 1, 1, 1, 999)');
    for ($i = 0; $i < 18; $i++) {
        $hex = bin2hex(random_bytes(16));
        $ins->execute([$pid, "portfolio/p{$pid}/{$hex}.jpg", "portfolio/p{$pid}/{$hex}_t.jpg", 'image/jpeg']);
    }
    checkError('21st photo → 409', upload($imgPath, $adminToken, 'zuviel.jpg', $marked('jpeg'), 'image/jpeg'), 409);
    $db->exec("DELETE FROM project_images WHERE project_id = {$pid} AND width = 1 AND height = 1");

    // Deleting photos and projects removes the files.
    $r = http('DELETE', "/admin/projects/{$pid}/images/" . ($img1['id'] ?? 0), null, auth($adminToken));
    check('delete a photo → file gone, project stays published', $r['status'] === 200 && !is_file($photoFile) && !is_file($thumbFile) && ($r['json']['data']['project']['is_published'] ?? false) === true);
    $r = http('DELETE', "/admin/projects/{$pid}/images/{$img2}", null, auth($adminToken));
    check('deleting the last photo unpublishes the project', ($r['json']['data']['project']['is_published'] ?? true) === false && !in_array($pid, array_column(http('GET', '/projects')['json']['data']['projects'] ?? [], 'id'), true));
    $r = http('PUT', "/admin/projects/{$pid}", $proj(['title' => "APITest Bad modern {$runId}", 'service_id' => null]), auth($adminToken));
    check('edit project → 200', $r['status'] === 200 && ($r['json']['data']['project']['title'] ?? '') === "APITest Bad modern {$runId}" && array_key_exists('service_id', $r['json']['data']['project'] ?? []) && $r['json']['data']['project']['service_id'] === null);
    $r2 = http('POST', '/admin/projects', $proj(['title' => "APITest Zweites {$runId}"]), auth($adminToken));
    $pid2 = (int) ($r2['json']['data']['project']['id'] ?? 0);
    $lastPhoto = upload("/admin/projects/{$pid2}/images", $adminToken, 'x.jpg', $marked('jpeg'), 'image/jpeg');
    $lastRow = $db->query('SELECT file_path FROM project_images WHERE id = ' . (int) ($lastPhoto['json']['data']['image']['id'] ?? 0))->fetchColumn();
    $allIds = array_column(http('GET', '/admin/projects', null, auth($adminToken))['json']['data']['projects'] ?? [], 'id');
    $r = http('PUT', '/admin/projects/order', ['ids' => array_merge(array_values(array_diff($allIds, [$pid])), [$pid])], auth($adminToken));
    check('reorder projects', $r['status'] === 200 && end($r['json']['data']['projects'])['id'] === $pid);
    check('delete project → photos removed from disk', http('DELETE', "/admin/projects/{$pid2}", null, auth($adminToken))['status'] === 200
        && !is_file(\Brovial\Helpers\MediaStorage::portfolioAbsolutePath((string) $lastRow)) && (int) $db->query("SELECT COUNT(*) FROM project_images WHERE project_id = {$pid2}")->fetchColumn() === 0);
    checkError('deleted project → 404', http('GET', "/admin/projects/{$pid2}", null, auth($adminToken)), 404);

    // ============================================================ production start check
    echo "\nProduktionskonfiguration\n";

    $Env = \Brovial\Helpers\Environment::class;
    $devConfig = require dirname(__DIR__) . '/config/config.php';
    // The template reads environment variables; read it without any, as on a fresh server.
    $savedEnv = [];
    foreach (['DB_HOST', 'DB_NAME', 'DB_USER', 'DB_PASS', 'JWT_SECRET', 'UPLOAD_PATH', 'CORS_ORIGIN', 'APP_ENV'] as $key) {
        $savedEnv[$key] = getenv($key);
        putenv($key);
    }
    $exampleConfig = require dirname(__DIR__) . '/config/config.production.example.php';
    foreach ($savedEnv as $key => $value) {
        if ($value !== false) {
            putenv("{$key}={$value}");
        }
    }
    if (getenv('JWT_SECRET') === false) {
        check('the dev key in config.php is the one the check knows', $devConfig['jwt']['secret'] === $Env::DEVELOPMENT_JWT_SECRET);
    }
    $problems = $Env::productionProblems(array_replace_recursive($devConfig, ['jwt' => ['secret' => $Env::DEVELOPMENT_JWT_SECRET]]));
    check('development JWT key is refused for production', count(preg_grep('/development key/', $problems)) === 1);
    check('short JWT key is refused', count(preg_grep('/shorter than 32/', $Env::productionProblems(['jwt' => ['secret' => 'kurz']]))) === 1);
    check('debug on is refused', count(preg_grep('/app\.debug/', $Env::productionProblems(['jwt' => ['secret' => bin2hex(random_bytes(32))], 'app' => ['debug' => true]]))) === 1);
    $exampleProblems = $Env::productionProblems($exampleConfig);
    check('the template refuses to run until every CHANGE_ME is replaced', count($exampleProblems) >= 15
        && count(preg_grep('/^db\.pass /', $exampleProblems)) === 1 && count(preg_grep('/^jwt\.secret /', $exampleProblems)) === 1
        && count(preg_grep('/^company\.iban /', $exampleProblems)) === 1 && count(preg_grep('/^cors\.allowed_origins\.0 /', $exampleProblems)) === 1, implode(' | ', $exampleProblems));
    check('template defaults: APP_ENV production, debug off, utf8mb4', $exampleConfig['app']['env'] === 'production' && $exampleConfig['app']['debug'] === false && $exampleConfig['db']['charset'] === 'utf8mb4');
    $filled = json_decode(str_replace('CHANGE_ME', 'X', json_encode($exampleConfig)), true);
    $filled['jwt']['secret'] = bin2hex(random_bytes(32));
    check('a filled-in template passes the check', $Env::productionProblems($filled) === []);

    // End to end: a second server with APP_ENV=production must refuse every request.
    $startServer = static function (int $port, array $env) {
        $process = proc_open(
            [PHP_BINARY, '-S', "127.0.0.1:{$port}", '-t', dirname(__DIR__) . '/public'],
            [0 => ['pipe', 'r'], 1 => ['file', PHP_OS_FAMILY === 'Windows' ? 'NUL' : '/dev/null', 'w'], 2 => ['file', PHP_OS_FAMILY === 'Windows' ? 'NUL' : '/dev/null', 'w']],
            $pipes,
            null,
            $env + getenv()
        );
        for ($i = 0; $i < 50; $i++) {
            $socket = @fsockopen('127.0.0.1', $port, $errno, $errstr, 0.1);
            if ($socket !== false) {
                fclose($socket);
                break;
            }
            usleep(100000);
        }
        return $process;
    };
    $probe = static function (int $port, string $path): array {
        $ch = curl_init("http://127.0.0.1:{$port}/api{$path}");
        curl_setopt_array($ch, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 10]);
        $raw = (string) curl_exec($ch);
        return ['status' => curl_getinfo($ch, CURLINFO_RESPONSE_CODE), 'json' => json_decode($raw, true), 'raw' => $raw];
    };
    $server = $startServer(8097, ['APP_ENV' => 'production', 'JWT_SECRET' => '']);
    $r = $probe(8097, '/services');
    proc_terminate($server);
    proc_close($server);
    checkError('APP_ENV=production with the dev JWT key → 503 for every request', $r, 503);
    check('…with a German message and no details', strpos($r['json']['message'] ?? '', 'nicht vollständig konfiguriert') !== false && strpos($r['raw'], 'jwt') === false);
    $server = $startServer(8098, ['APP_ENV' => 'production', 'JWT_SECRET' => bin2hex(random_bytes(32))]);
    $r = $probe(8098, '/services');
    proc_terminate($server);
    proc_close($server);
    check('APP_ENV=production with an own JWT key → API answers', $r['status'] === 200 && count($r['json']['data']['services'] ?? []) >= 16, (string) $r['status']);

    // ============================================================ CORS
    echo "\nCORS\n";

    $r = http('OPTIONS', '/auth/login', null, ['Origin: http://localhost:53421', 'Access-Control-Request-Method: POST', 'Access-Control-Request-Headers: content-type, authorization']);
    check('preflight from Flutter web dev origin → 204 + allow origin', $r['status'] === 204 && ($r['headers']['access-control-allow-origin'] ?? '') === 'http://localhost:53421' && stripos($r['headers']['access-control-allow-headers'] ?? '', 'Authorization') !== false);
    $r = http('GET', '/services', null, ['Origin: https://evil.example']);
    check('foreign origin gets no CORS header', $r['status'] === 200 && !isset($r['headers']['access-control-allow-origin']));
    $r = http('POST', '/auth/login', ['email' => 'x@example.test'], ['Origin: http://127.0.0.1:8081']);
    check('error responses also carry CORS headers', $r['status'] === 422 && ($r['headers']['access-control-allow-origin'] ?? '') === 'http://127.0.0.1:8081');
} finally {
    cleanup($db);
}

echo "\n{$passed} passed, {$failed} failed\n";
exit($failed === 0 ? 0 : 1);
