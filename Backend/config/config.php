<?php
// BROVIAL backend configuration.
// This is the only place the database credentials live.
// Every value can be overridden by an environment variable of the same name
// (e.g. on a server: SetEnv DB_PASS ... in the vhost), so production secrets
// do not have to be written into this file.

declare(strict_types=1);

$env = static function (string $key, string $default): string {
    $value = getenv($key);
    return ($value === false || $value === '') ? $default : $value;
};

return [
'db' => [
    'host'    => $env('DB_HOST', 'srv1796.hstgr.io'),
    'port'    => (int) $env('DB_PORT', '3306'),
    'name'    => $env('DB_NAME', 'u182014959_brovial'),
    'user'    => $env('DB_USER', 'u182014959_brovial'),
    'pass'    => $env('DB_PASS', 'Brovial@2026'),
    'charset' => 'utf8mb4',
],
    'app' => [
        // development | production. With production the API refuses to start while
        // this file's development JWT key or debug output is in use (Helpers/Environment.php).
        // For a server use config.production.example.php instead of this file.
        'env'   => $env('APP_ENV', 'development'),
        // Set APP_DEBUG=1 locally to include exception details in error responses.
        'debug' => $env('APP_DEBUG', '0') === '1',
    ],
    'jwt' => [
        // HS256 signing key, at least 32 bytes. Generated locally for development.
        // Set JWT_SECRET on any shared or production server; changing it logs everyone out.
        'secret' => $env('JWT_SECRET', '681d9b4921f14f32394c0e2c6f5c0fc87478658fb8cf110e34eb70ec9a489930'),
        'issuer' => $env('JWT_ISSUER', 'brovial-api'),
        'ttl'    => (int) $env('JWT_TTL', '28800'), // seconds (8 hours)
    ],
    'login_limit' => [
        // Lock an email + IP pair after this many failed logins inside the window.
        'max_attempts'       => (int) $env('LOGIN_MAX_ATTEMPTS', '5'),
        // Lock an email from any IP after this many failures (slows distributed guessing).
        'max_attempts_email' => (int) $env('LOGIN_MAX_ATTEMPTS_EMAIL', '20'),
        'window_seconds'     => (int) $env('LOGIN_WINDOW_SECONDS', '900'), // 15 minutes
    ],
    'uploads' => [
        // Outside the web root (C:\xampp\brovial_storage\uploads), so files can
        // never be requested directly; they are served by GET /api/requests/{id}/media/{mediaId}.
        'path'             => $env('UPLOAD_PATH', dirname(__DIR__, 4) . DIRECTORY_SEPARATOR . 'brovial_storage' . DIRECTORY_SEPARATOR . 'uploads'),
        'max_image_bytes'  => (int) $env('UPLOAD_MAX_IMAGE_BYTES', (string) (10 * 1024 * 1024)),  // 10 MB
        'max_video_bytes'  => (int) $env('UPLOAD_MAX_VIDEO_BYTES', (string) (100 * 1024 * 1024)), // 100 MB
        'max_files'        => (int) $env('UPLOAD_MAX_FILES', '10'), // per request
        // php.ini must allow the largest file: upload_max_filesize >= 100M,
        // post_max_size a bit larger (multipart overhead), see README.
    ],
    'billing' => [
        'vat_rate'         => 19,   // percent, German standard rate
        'offer_valid_days' => 30,   // default validity of an offer
        'payment_days'     => 14,   // default payment term of an invoice
    ],
    // Seller details printed on invoices (§ 14 UStG requires name, address and
    // tax number or VAT ID). PLACEHOLDERS: replace with the real company data.
    'company' => [
        'name'    => $env('COMPANY_NAME', 'BROVIAL GmbH'),
        'street'  => $env('COMPANY_STREET', 'Musterstraße 1'),
        'zip'     => $env('COMPANY_ZIP', '10115'),
        'city'    => $env('COMPANY_CITY', 'Berlin'),
        'phone'   => $env('COMPANY_PHONE', '+49 30 1234560'),
        'email'   => $env('COMPANY_EMAIL', 'info@brovial.de'),
        'vat_id'  => $env('COMPANY_VAT_ID', 'DE000000000'),
        'iban'    => $env('COMPANY_IBAN', 'DE00 0000 0000 0000 0000 00'),
        'bic'     => $env('COMPANY_BIC', 'XXXXDEXXXXX'),
        'bank'    => $env('COMPANY_BANK', 'Musterbank'),
        'manager' => $env('COMPANY_MANAGER', 'Max Mustermann'),
        'register' => $env('COMPANY_REGISTER', 'Amtsgericht Berlin, HRB 000000'),
    ],
    'cors' => [
        // Regexes for allowed browser origins. Flutter web dev servers use a random
        // localhost port, so any localhost / 127.0.0.1 port is allowed.
        // Add the production web origin here, e.g. '#^https://app\.brovial\.de$#'.
        'allowed_origins' => [
           '#^https://yourname\.infinityfreeapp\.com$#',
        ],
    ],
];
