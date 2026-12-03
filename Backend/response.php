<?php
// Shared JSON response format + CORS. Included by public/index.php and legacy scripts.
//
//   success: {"success":true,  "message":"...", "data":{...}}
//   error:   {"success":false, "message":"...", "code":NNN}
//            plus "errors":{"field":"message"} for validation failures (422 / 409)

declare(strict_types=1);

require_once __DIR__ . '/src/autoload.php';

// CORS headers for allowed origins (config.php), 204 for OPTIONS preflight.
\Brovial\Middleware\Cors::handle();

/**
 * Sends a JSON response and ends the request.
 * For $success = false the HTTP status is repeated as "code"; non-null $data is kept as "data".
 */
function jsonResponse(bool $success, string $message, $data = null, int $statusCode = 200): void
{
    $payload = ['success' => $success, 'message' => $message];
    if ($success) {
        $payload['data'] = $data;
    } else {
        $payload['code'] = $statusCode;
        if ($data !== null) {
            $payload['data'] = $data;
        }
    }
    sendJson($payload, $statusCode);
}

/**
 * Error response: {"success":false,"message":"...","code":NNN[,"errors":{...}]}
 * @param array<string,string> $errors  field => message
 * @param array<string,string> $headers extra headers, e.g. Retry-After
 */
function errorResponse(string $message, int $statusCode, array $errors = [], array $headers = []): void
{
    foreach ($headers as $name => $value) {
        header("{$name}: {$value}");
    }
    $payload = ['success' => false, 'message' => $message, 'code' => $statusCode];
    if ($errors !== []) {
        $payload['errors'] = $errors;
    }
    sendJson($payload, $statusCode);
}

function sendJson(array $payload, int $statusCode): void
{
    http_response_code($statusCode);
    header('Content-Type: application/json; charset=utf-8');
    header('X-Content-Type-Options: nosniff');

    $jsonFlags = JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE | JSON_PARTIAL_OUTPUT_ON_ERROR;

    $encodedPayload = json_encode($payload, $jsonFlags);
    if ($encodedPayload === false) {
        $encodedPayload = json_encode([
            'success' => false,
            'message' => 'Antwort konnte nicht erzeugt werden.',
            'code'    => 500,
        ], $jsonFlags);
        http_response_code(500);
    }

    echo $encodedPayload !== false ? $encodedPayload : '{"success":false,"message":"Antwort konnte nicht erzeugt werden.","code":500}';
    exit;
}

/** Decoded JSON body as an array; [] when missing or invalid. (Legacy helper; the API uses Request::json().) */
function getJsonInput(): array
{
    $input = json_decode((string) file_get_contents('php://input'), true);
    return is_array($input) ? $input : [];
}

function generateId(): string
{
    return bin2hex(random_bytes(16));
}

// APP_ENV=production with the development JWT key, open placeholders or debug on:
// 503 for every request (needs errorResponse above, so it runs last).
\Brovial\Helpers\Environment::assertReady();
