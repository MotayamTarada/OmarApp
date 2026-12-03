<?php

declare(strict_types=1);

namespace Brovial\Helpers;

use RuntimeException;

/** Read-only access to config/config.php using dotted keys, e.g. Config::get('jwt.secret'). */
final class Config
{
    private static ?array $config = null;

    public static function all(): array
    {
        if (self::$config === null) {
            self::$config = require dirname(__DIR__, 2) . '/config/config.php';
        }
        return self::$config;
    }

    /** @return mixed */
    public static function get(string $key)
    {
        $value = self::all();
        foreach (explode('.', $key) as $part) {
            if (!is_array($value) || !array_key_exists($part, $value)) {
                throw new RuntimeException("Missing config key: {$key}");
            }
            $value = $value[$part];
        }
        return $value;
    }
}
