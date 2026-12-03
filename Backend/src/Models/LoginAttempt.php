<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use PDO;

/**
 * Failed-login bookkeeping for rate limiting. All time maths happens in MySQL
 * (NOW()) so PHP and DB clocks/time zones cannot disagree.
 */
final class LoginAttempt
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /**
     * Seconds until the next login may be tried, or 0 if not locked.
     * Locked while at least $max failures for (email + ip) are inside the window,
     * or at least $maxEmail failures for the email from any IP.
     */
    public function lockedForSeconds(string $email, string $ip, int $max, int $maxEmail, int $window): int
    {
        $perPair = $this->secondsUntilBelow(
            'SELECT TIMESTAMPDIFF(SECOND, created_at, NOW()) FROM login_attempts
             WHERE email = :email AND ip_address = :ip AND created_at > NOW() - INTERVAL :window SECOND
             ORDER BY created_at DESC, id DESC LIMIT 1 OFFSET :offset',
            ['email' => $email, 'ip' => $ip],
            $max,
            $window
        );
        $perEmail = $this->secondsUntilBelow(
            'SELECT TIMESTAMPDIFF(SECOND, created_at, NOW()) FROM login_attempts
             WHERE email = :email AND created_at > NOW() - INTERVAL :window SECOND
             ORDER BY created_at DESC, id DESC LIMIT 1 OFFSET :offset',
            ['email' => $email],
            $maxEmail,
            $window
        );
        return max($perPair, $perEmail);
    }

    public function recordFailure(string $email, string $ip): void
    {
        $st = $this->db->prepare('INSERT INTO login_attempts (email, ip_address) VALUES (?, ?)');
        $st->execute([$email, $ip]);

        // Keep the table small: failures older than a day are never needed.
        $this->db->exec('DELETE FROM login_attempts WHERE created_at < NOW() - INTERVAL 1 DAY');
    }

    public function clear(string $email, string $ip): void
    {
        $st = $this->db->prepare('DELETE FROM login_attempts WHERE email = ? AND ip_address = ?');
        $st->execute([$email, $ip]);
    }

    /**
     * The lock lifts when the $max-th most recent failure leaves the window.
     * @param array<string,string> $params
     */
    private function secondsUntilBelow(string $sql, array $params, int $max, int $window): int
    {
        if ($max < 1) {
            return 0;
        }
        $st = $this->db->prepare($sql);
        foreach ($params as $key => $value) {
            $st->bindValue($key, $value);
        }
        $st->bindValue('window', $window, PDO::PARAM_INT);
        $st->bindValue('offset', $max - 1, PDO::PARAM_INT);
        $st->execute();

        $age = $st->fetchColumn();
        if ($age === false) {
            return 0;
        }
        return max(1, $window - (int) $age);
    }
}
