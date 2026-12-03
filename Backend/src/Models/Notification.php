<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use PDO;

/** In-app notifications (table notifications). */
final class Notification
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    public function notifyUser(int $userId, string $type, string $title, ?string $body, ?string $link): void
    {
        $this->db->prepare('INSERT INTO notifications (user_id, type, title, body, link) VALUES (?, ?, ?, ?, ?)')
            ->execute([$userId, $type, mb_substr($title, 0, 200), $body === null ? null : mb_substr($body, 0, 1000), $link]);
    }

    public function notifyAdmins(string $type, string $title, ?string $body, ?string $link): void
    {
        $this->db->prepare(
            "INSERT INTO notifications (user_id, type, title, body, link)
             SELECT id, ?, ?, ?, ? FROM users WHERE role = 'admin' AND is_active = 1"
        )->execute([$type, mb_substr($title, 0, 200), $body === null ? null : mb_substr($body, 0, 1000), $link]);
    }

    /** @return array{items:list<array<string,mixed>>,unread:int} */
    public function listForUser(int $userId, int $limit = 50): array
    {
        $st = $this->db->prepare(
            'SELECT id, type, title, body, link, read_at, created_at FROM notifications
             WHERE user_id = :user ORDER BY created_at DESC, id DESC LIMIT :limit'
        );
        $st->bindValue('user', $userId, PDO::PARAM_INT);
        $st->bindValue('limit', $limit, PDO::PARAM_INT);
        $st->execute();
        $items = array_map(static function (array $n): array {
            $n['is_read'] = $n['read_at'] !== null;
            return $n;
        }, $st->fetchAll());

        $st = $this->db->prepare('SELECT COUNT(*) FROM notifications WHERE user_id = ? AND read_at IS NULL');
        $st->execute([$userId]);
        return ['items' => $items, 'unread' => (int) $st->fetchColumn()];
    }

    /** @return bool false if the notification does not belong to the user */
    public function markRead(int $userId, int $id): bool
    {
        $st = $this->db->prepare('SELECT id FROM notifications WHERE id = ? AND user_id = ?');
        $st->execute([$id, $userId]);
        if ($st->fetchColumn() === false) {
            return false;
        }
        $this->db->prepare('UPDATE notifications SET read_at = COALESCE(read_at, NOW()) WHERE id = ?')->execute([$id]);
        return true;
    }

    public function markAllRead(int $userId): int
    {
        $st = $this->db->prepare('UPDATE notifications SET read_at = NOW() WHERE user_id = ? AND read_at IS NULL');
        $st->execute([$userId]);
        return $st->rowCount();
    }
}
