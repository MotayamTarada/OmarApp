<?php

declare(strict_types=1);

namespace Brovial\Middleware;

use Brovial\Helpers\Config;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Jwt;
use Brovial\Helpers\Request;
use Brovial\Models\User;
use InvalidArgumentException;

/** Issues access tokens and resolves the signed-in user for protected routes. */
final class Auth
{
    /** @return array{token:string,token_type:string,expires_in:int,expires_at:int} */
    public static function issueToken(array $user, ?int $ttl = null): array
    {
        $now = time();
        $ttl = $ttl ?? (int) Config::get('jwt.ttl');
        $exp = $now + $ttl;

        $token = Jwt::encode([
            'iss'  => Config::get('jwt.issuer'),
            'sub'  => (string) $user['id'],
            'role' => $user['role'],
            'iat'  => $now,
            'nbf'  => $now,
            'exp'  => $exp,
        ], (string) Config::get('jwt.secret'));

        return ['token' => $token, 'token_type' => 'Bearer', 'expires_in' => $ttl, 'expires_at' => $exp];
    }

    /**
     * The signed-in, active user. The role is read from the database, not from
     * the token, so role changes and deactivation take effect immediately.
     * @throws HttpException 401
     */
    public static function user(): array
    {
        $token = Request::bearerToken();
        if ($token === null) {
            throw self::unauthorized('Nicht angemeldet.');
        }

        try {
            $claims = Jwt::decode($token, (string) Config::get('jwt.secret'), (string) Config::get('jwt.issuer'));
        } catch (InvalidArgumentException $e) {
            throw self::unauthorized('Sitzung abgelaufen oder ungültig. Bitte erneut anmelden.');
        }

        $sub = $claims['sub'] ?? null;
        $id = is_string($sub) && ctype_digit($sub) ? (int) $sub : 0;
        $user = $id > 0 ? (new User())->findById($id) : null;

        if ($user === null || (int) $user['is_active'] !== 1) {
            throw self::unauthorized('Sitzung abgelaufen oder ungültig. Bitte erneut anmelden.');
        }
        return $user;
    }

    /**
     * @param string[] $roles
     * @throws HttpException 401 / 403
     */
    public static function requireRole(array $roles): array
    {
        $user = self::user();
        if (!in_array($user['role'], $roles, true)) {
            throw new HttpException('Keine Berechtigung für diese Aktion.', 403);
        }
        return $user;
    }

    private static function unauthorized(string $message): HttpException
    {
        return new HttpException($message, 401, [], ['WWW-Authenticate' => 'Bearer']);
    }
}
