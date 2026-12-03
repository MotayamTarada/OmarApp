<?php

declare(strict_types=1);

namespace Brovial\Helpers;

use InvalidArgumentException;
use RuntimeException;

/** Minimal HS256 JSON Web Token implementation (RFC 7519). Only HS256 is accepted. */
final class Jwt
{
    private const LEEWAY = 30; // seconds of clock skew tolerated for exp / nbf / iat

    /** @param array<string,mixed> $claims */
    public static function encode(array $claims, string $secret): string
    {
        self::assertSecret($secret);
        $header = self::b64(json_encode(['alg' => 'HS256', 'typ' => 'JWT'], JSON_THROW_ON_ERROR));
        $payload = self::b64(json_encode($claims, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE));
        $signature = self::b64(hash_hmac('sha256', "{$header}.{$payload}", $secret, true));
        return "{$header}.{$payload}.{$signature}";
    }

    /**
     * Verifies signature, algorithm, issuer and time claims.
     * @return array<string,mixed> the claims
     * @throws InvalidArgumentException when the token is not valid for any reason
     */
    public static function decode(string $token, string $secret, string $issuer, ?int $now = null): array
    {
        self::assertSecret($secret);
        $now ??= time();

        $parts = explode('.', $token);
        if (count($parts) !== 3) {
            throw new InvalidArgumentException('malformed');
        }
        [$h64, $p64, $s64] = $parts;

        $header = json_decode(self::unb64($h64), true);
        if (!is_array($header) || ($header['alg'] ?? null) !== 'HS256' || ($header['typ'] ?? 'JWT') !== 'JWT') {
            throw new InvalidArgumentException('bad header');
        }

        $expected = hash_hmac('sha256', "{$h64}.{$p64}", $secret, true);
        if (!hash_equals($expected, self::unb64($s64))) {
            throw new InvalidArgumentException('bad signature');
        }

        $claims = json_decode(self::unb64($p64), true);
        if (!is_array($claims)) {
            throw new InvalidArgumentException('bad payload');
        }
        if (($claims['iss'] ?? null) !== $issuer) {
            throw new InvalidArgumentException('bad issuer');
        }
        if (!is_int($claims['exp'] ?? null) || $claims['exp'] + self::LEEWAY < $now) {
            throw new InvalidArgumentException('expired');
        }
        if (is_int($claims['nbf'] ?? null) && $claims['nbf'] - self::LEEWAY > $now) {
            throw new InvalidArgumentException('not yet valid');
        }
        if (is_int($claims['iat'] ?? null) && $claims['iat'] - self::LEEWAY > $now) {
            throw new InvalidArgumentException('issued in the future');
        }
        return $claims;
    }

    private static function assertSecret(string $secret): void
    {
        if (strlen($secret) < 32) {
            throw new RuntimeException('JWT secret must be at least 32 bytes (config.php: jwt.secret).');
        }
    }

    private static function b64(string $data): string
    {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }

    private static function unb64(string $data): string
    {
        if ($data === '' || preg_match('/[^A-Za-z0-9\-_]/', $data)) {
            throw new InvalidArgumentException('bad encoding');
        }
        $decoded = base64_decode(strtr($data, '-_', '+/') . str_repeat('=', (4 - strlen($data) % 4) % 4), true);
        if ($decoded === false) {
            throw new InvalidArgumentException('bad encoding');
        }
        return $decoded;
    }
}
