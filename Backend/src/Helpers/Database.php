<?php
// Shared PDO connection built from config/config.php. PHP 8.0 compatible.

declare(strict_types=1);

namespace Brovial\Helpers;

use PDO;

final class Database
{
    private static ?PDO $pdo = null;

    /** Returns the shared connection, opening it on first use. Throws PDOException on failure. */
    public static function connection(): PDO
    {
        if (self::$pdo === null) {
            self::$pdo = self::connect(Config::get('db'));
        }
        return self::$pdo;
    }

    /** @param array{host:string,port:int,name:string,user:string,pass:string,charset:string} $db */
    public static function connect(array $db): PDO
    {
        $dsn = sprintf(
            'mysql:host=%s;port=%d;dbname=%s;charset=%s',
            $db['host'],
            $db['port'],
            $db['name'],
            $db['charset']
        );

        $pdo = new PDO($dsn, $db['user'], $db['pass'], [
            PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            // Real prepared statements, so ints and strings keep their types.
            PDO::ATTR_EMULATE_PREPARES   => false,
            PDO::ATTR_STRINGIFY_FETCHES  => false,
        ]);

        // Same clock as PHP (date.timezone = Europe/Berlin): NOW(), CURDATE()
        // and TIMESTAMP columns use the current Berlin offset (incl. summer time).
        // The MySQL server itself runs on the Windows system time zone.
        $pdo->prepare('SET time_zone = ?')->execute([(new \DateTimeImmutable())->format('P')]);

        return $pdo;
    }
}
