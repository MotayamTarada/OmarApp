<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use PDO;

final class User
{
    /** Columns that may leave the API. password_hash is never among them. */
    private const PUBLIC_FIELDS = ['id', 'role', 'first_name', 'last_name', 'email', 'phone', 'company', 'street', 'zip', 'city', 'created_at'];

    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    public function findById(int $id): ?array
    {
        $st = $this->db->prepare('SELECT * FROM users WHERE id = ?');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : $row;
    }

    public function findByEmail(string $email): ?array
    {
        $st = $this->db->prepare('SELECT * FROM users WHERE email = ?');
        $st->execute([$email]);
        $row = $st->fetch();
        return $row === false ? null : $row;
    }

    /**
     * Creates a customer account. The role is fixed to "customer": admins and
     * employees are created by an admin, never through public registration.
     * @param array<string,?string> $data validated fields
     * @throws \PDOException 23000 when the email is already taken
     */
    public function createCustomer(array $data, string $passwordHash): int
    {
        $st = $this->db->prepare(
            'INSERT INTO users (role, first_name, last_name, email, password_hash, phone, company, street, zip, city)
             VALUES (\'customer\', ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        $st->execute([
            $data['first_name'], $data['last_name'], $data['email'], $passwordHash,
            $data['phone'] ?? null, $data['company'] ?? null, $data['street'] ?? null,
            $data['zip'] ?? null, $data['city'] ?? null,
        ]);
        return (int) $this->db->lastInsertId();
    }

    public function recordLogin(int $id, ?string $newHash = null): void
    {
        if ($newHash !== null) {
            $st = $this->db->prepare('UPDATE users SET last_login_at = NOW(), password_hash = ? WHERE id = ?');
            $st->execute([$newHash, $id]);
            return;
        }
        $st = $this->db->prepare('UPDATE users SET last_login_at = NOW() WHERE id = ?');
        $st->execute([$id]);
    }

    public static function toPublic(array $row): array
    {
        return array_intersect_key($row, array_flip(self::PUBLIC_FIELDS));
    }
}
