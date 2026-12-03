<?php

declare(strict_types=1);

namespace Brovial\Helpers;

/**
 * Runtime environment (APP_ENV) and the production start check.
 *
 * With APP_ENV=production the API refuses to answer (503 for every request)
 * while the configuration is unsafe:
 *   - the JWT key is the development key from config/config.php (it is in the
 *     repository, so anyone could sign valid tokens), or shorter than 32 bytes
 *   - a "CHANGE_ME" placeholder from config.production.example.php is left
 *   - debug output is switched on
 * The reasons go to the PHP error log only, never to the client.
 */
final class Environment
{
    /** Must equal the default of jwt.secret in config/config.php (checked by the tests). */
    public const DEVELOPMENT_JWT_SECRET = '681d9b4921f14f32394c0e2c6f5c0fc87478658fb8cf110e34eb70ec9a489930';

    public const PLACEHOLDER = 'CHANGE_ME';

    /** APP_ENV from the server environment, else app.env from the config, else "development". */
    public static function name(): string
    {
        $env = getenv('APP_ENV');
        if (is_string($env) && $env !== '') {
            return strtolower($env);
        }
        $config = Config::all();
        return strtolower((string) ($config['app']['env'] ?? 'development'));
    }

    public static function isProduction(): bool
    {
        return self::name() === 'production';
    }

    /**
     * Reasons why $config must not run in production (empty list = fine).
     * @return list<string>
     */
    public static function productionProblems(array $config): array
    {
        $problems = [];
        $secret = (string) ($config['jwt']['secret'] ?? '');
        if (hash_equals(self::DEVELOPMENT_JWT_SECRET, $secret)) {
            $problems[] = 'jwt.secret is the development key from config.php; set a new random JWT_SECRET';
        } elseif (strlen($secret) < 32) {
            $problems[] = 'jwt.secret is shorter than 32 bytes';
        }
        if (!empty($config['app']['debug'])) {
            $problems[] = 'app.debug is on (exception details would reach clients)';
        }
        foreach (self::placeholders($config) as $key) {
            $problems[] = "{$key} still contains the placeholder " . self::PLACEHOLDER;
        }
        return $problems;
    }

    /**
     * Called once per request (response.php). In production with an unsafe
     * configuration: logs the reasons and answers 503.
     */
    public static function assertReady(): void
    {
        if (!self::isProduction()) {
            return;
        }
        $problems = self::productionProblems(Config::all());
        if ($problems === []) {
            return;
        }
        foreach ($problems as $problem) {
            error_log("BROVIAL refuses to start (APP_ENV=production): {$problem}");
        }
        errorResponse('Der Server ist nicht vollständig konfiguriert. Bitte die Produktionskonfiguration prüfen.', 503);
    }

    /** @return list<string> dotted keys whose value contains the placeholder */
    private static function placeholders(array $values, string $prefix = ''): array
    {
        $found = [];
        foreach ($values as $key => $value) {
            $path = $prefix === '' ? (string) $key : "{$prefix}.{$key}";
            if (is_array($value)) {
                $found = array_merge($found, self::placeholders($value, $path));
            } elseif (is_string($value) && strpos($value, self::PLACEHOLDER) !== false) {
                $found[] = $path;
            }
        }
        return $found;
    }
}
