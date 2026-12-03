<?php

declare(strict_types=1);

namespace Brovial\Helpers;

/** Read-only helpers around the current HTTP request. */
final class Request
{
    private const MAX_JSON_BYTES = 1048576; // 1 MB

    public static function method(): string
    {
        return strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
    }

    /**
     * Route path starting at "/api", independent of where the backend is mounted:
     *   Apache:  /OmarApp/Backend/api/services  -> /api/services
     *   php -S:  /api/services                  -> /api/services
     */
    public static function path(): string
    {
        $path = (string) parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
        $pos = strpos($path . '/', '/api/');
        if ($pos !== false) {
            $path = substr($path, $pos);
        }
        $path = rtrim($path, '/');
        return $path === '' ? '/' : $path;
    }

    /**
     * Decoded JSON object body. Missing body = empty array.
     * @return array<string,mixed>
     */
    public static function json(): array
    {
        $raw = file_get_contents('php://input', false, null, 0, self::MAX_JSON_BYTES + 1);
        if ($raw === false || trim($raw) === '') {
            return [];
        }
        if (strlen($raw) > self::MAX_JSON_BYTES) {
            throw new HttpException('Die Anfrage ist zu groß.', 413);
        }
        $data = json_decode($raw, true, 32);
        // Must be a JSON object; a JSON array like [1,2] is rejected.
        if (!is_array($data) || ($data !== [] && self::isList($data))) {
            throw new HttpException('Ungültiges JSON im Anfragekörper.', 400);
        }
        return $data;
    }

    public static function bearerToken(): ?string
    {
        $header = $_SERVER['HTTP_AUTHORIZATION']
            ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
            ?? null;

        if ($header === null && function_exists('apache_request_headers')) {
            foreach (apache_request_headers() as $name => $value) {
                if (strcasecmp($name, 'Authorization') === 0) {
                    $header = $value;
                    break;
                }
            }
        }

        if (!is_string($header) || !preg_match('/^Bearer\s+([A-Za-z0-9\-_]+\.[A-Za-z0-9\-_]+\.[A-Za-z0-9\-_]+)$/', trim($header), $m)) {
            return null;
        }
        return $m[1];
    }

    /** Client IP from the socket. X-Forwarded-For is ignored because clients can forge it. */
    public static function clientIp(): string
    {
        return (string) ($_SERVER['REMOTE_ADDR'] ?? '0.0.0.0');
    }

    /** array_is_list() only exists from PHP 8.1. */
    private static function isList(array $array): bool
    {
        $i = 0;
        foreach ($array as $key => $_) {
            if ($key !== $i++) {
                return false;
            }
        }
        return true;
    }
}
