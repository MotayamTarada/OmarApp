<?php

declare(strict_types=1);

namespace Brovial\Middleware;

use Brovial\Helpers\Config;

/**
 * CORS for the Flutter web app. Only origins matching config cors.allowed_origins
 * get CORS headers. Native mobile apps send no Origin header and are unaffected.
 */
final class Cors
{
    /** Sends CORS headers and ends OPTIONS preflight requests with 204. */
    public static function handle(): void
    {
        $origin = $_SERVER['HTTP_ORIGIN'] ?? '';

        if (is_string($origin) && $origin !== '' && self::isAllowed($origin)) {
            header('Access-Control-Allow-Origin: ' . $origin);
            header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
            header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With, Range');
            header('Access-Control-Expose-Headers: Retry-After, Content-Range, Content-Disposition, Accept-Ranges');
            header('Access-Control-Max-Age: 86400');
        }
        header('Vary: Origin', false);

        if (strtoupper($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
            http_response_code(204);
            exit;
        }
    }

    public static function isAllowed(string $origin): bool
    {
        foreach ((array) Config::get('cors.allowed_origins') as $pattern) {
            if ($pattern === '*' || preg_match($pattern, $origin) === 1) {
                return true;
            }
        }
        return false;
    }
}
