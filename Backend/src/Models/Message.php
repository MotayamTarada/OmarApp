<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use PDO;

/** Chat messages per request between the customer and BROVIAL (admins). */
final class Message
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /** Stores a message and (optionally) notifies the other side. */
    public function create(int $requestId, int $senderId, string $body, bool $notify = true): array
    {
        $this->db->prepare('INSERT INTO messages (request_id, sender_id, body) VALUES (?, ?, ?)')
            ->execute([$requestId, $senderId, $body]);
        $id = (int) $this->db->lastInsertId();

        if ($notify) {
            $st = $this->db->prepare(
                'SELECT r.customer_id, r.request_number, u.role FROM requests r, users u WHERE r.id = ? AND u.id = ?'
            );
            $st->execute([$requestId, $senderId]);
            $info = $st->fetch();
            $excerpt = mb_strlen($body) > 140 ? mb_substr($body, 0, 140) . '…' : $body;
            $notifications = new Notification($this->db);
            if ($info['role'] === 'customer') {
                $notifications->notifyAdmins('message', "Neue Nachricht zu {$info['request_number']}", $excerpt, "/admin/anfragen/{$requestId}/chat");
            } else {
                $notifications->notifyUser((int) $info['customer_id'], 'message', 'Neue Nachricht von BROVIAL', $excerpt, "/anfragen/{$requestId}/chat");
            }
        }
        return $this->find($id);
    }

    public function find(int $id): array
    {
        $st = $this->db->prepare(self::SELECT . ' WHERE m.id = ?');
        $st->execute([$id]);
        return self::shape($st->fetch());
    }

    /**
     * Messages of a request, oldest first. With $afterId only newer ones
     * (for polling). At most $limit (the newest ones when not polling).
     * @return list<array<string,mixed>>
     */
    public function listForRequest(int $requestId, int $afterId, int $limit): array
    {
        if ($afterId > 0) {
            $st = $this->db->prepare(self::SELECT . ' WHERE m.request_id = :r AND m.id > :after ORDER BY m.id LIMIT :limit');
            $st->bindValue('after', $afterId, PDO::PARAM_INT);
        } else {
            $st = $this->db->prepare(
                'SELECT * FROM (' . self::SELECT . ' WHERE m.request_id = :r ORDER BY m.id DESC LIMIT :limit) x ORDER BY id'
            );
        }
        $st->bindValue('r', $requestId, PDO::PARAM_INT);
        $st->bindValue('limit', $limit, PDO::PARAM_INT);
        $st->execute();
        return array_map([self::class, 'shape'], $st->fetchAll());
    }

    /** Marks the other side's messages as read for the reader's role. */
    public function markRead(int $requestId, string $readerRole): void
    {
        $senderRoleCondition = $readerRole === 'customer' ? "s.role <> 'customer'" : "s.role = 'customer'";
        $this->db->prepare(
            "UPDATE messages m JOIN users s ON s.id = m.sender_id
             SET m.read_at = NOW() WHERE m.request_id = ? AND m.read_at IS NULL AND {$senderRoleCondition}"
        )->execute([$requestId]);
    }

    /**
     * Admin inbox: every request with messages, newest conversation first,
     * with the last message and the number of unread customer messages.
     * @return array{conversations: list<array<string,mixed>>, unread_total: int}
     */
    public function conversations(bool $unreadOnly, int $limit): array
    {
        $unread = "(SELECT COUNT(*) FROM messages u JOIN users us ON us.id = u.sender_id
                    WHERE u.request_id = r.id AND u.read_at IS NULL AND us.role = 'customer')";
        $st = $this->db->prepare(
            "SELECT r.id AS request_id, r.request_number, r.title, r.status, CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
                    m.id AS last_message_id, m.body AS last_body, m.created_at AS last_message_at,
                    (s.role = 'customer') AS last_from_customer, {$unread} AS unread
             FROM requests r
             JOIN users c ON c.id = r.customer_id
             JOIN messages m ON m.id = (SELECT MAX(x.id) FROM messages x WHERE x.request_id = r.id)
             JOIN users s ON s.id = m.sender_id
             " . ($unreadOnly ? "WHERE {$unread} > 0" : '') . "
             ORDER BY m.id DESC LIMIT :limit"
        );
        $st->bindValue('limit', $limit, PDO::PARAM_INT);
        $st->execute();
        $rows = array_map(static function (array $row): array {
            $row['request_id'] = (int) $row['request_id'];
            $row['last_message_id'] = (int) $row['last_message_id'];
            $row['unread'] = (int) $row['unread'];
            $row['last_from_customer'] = (int) $row['last_from_customer'] === 1;
            $body = $row['last_body'];
            $row['last_body'] = mb_strlen($body) > 140 ? mb_substr($body, 0, 140) . '…' : $body;
            return $row;
        }, $st->fetchAll());
        $total = (int) $this->db->query(
            "SELECT COUNT(*) FROM messages m JOIN users s ON s.id = m.sender_id WHERE m.read_at IS NULL AND s.role = 'customer'"
        )->fetchColumn();
        return ['conversations' => $rows, 'unread_total' => $total];
    }

    /** Messages sent by a user in the last $seconds (rate limit). */
    public function countRecent(int $senderId, int $seconds): int
    {
        $st = $this->db->prepare('SELECT COUNT(*) FROM messages WHERE sender_id = ? AND created_at > NOW() - INTERVAL ? SECOND');
        $st->execute([$senderId, $seconds]);
        return (int) $st->fetchColumn();
    }

    private const SELECT = "SELECT m.id, m.request_id, m.sender_id, s.role AS sender_role,
            CASE WHEN s.role = 'customer' THEN CONCAT(s.first_name, ' ', s.last_name) ELSE 'BROVIAL' END AS sender_name,
            m.body, m.read_at, m.created_at
        FROM messages m JOIN users s ON s.id = m.sender_id";

    private static function shape(array $row): array
    {
        $row['from_customer'] = $row['sender_role'] === 'customer';
        $row['is_read'] = $row['read_at'] !== null;
        unset($row['sender_role']);
        return $row;
    }
}
