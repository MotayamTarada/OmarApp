<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use PDO;

final class User
{
    /** Columns that may leave the API. password_hash is never among them. */
    private const PUBLIC_FIELDS = ['id', 'role', 'first_name', 'last_name', 'email', 'phone', 'company', 'street', 'zip', 'city', 'is_guest', 'created_at'];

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

    /**
     * Customer for a request sent without an account. The password is random
     * and never revealed, so nobody can log in until the guest registers.
     * @param array{first_name:string,last_name:string,email:string,phone:string} $contact
     * @throws \PDOException 23000 when the email is already taken
     */
    public function createGuest(array $contact, ?string $street, ?string $zip, ?string $city, string $claimHash): int
    {
        $st = $this->db->prepare(
            'INSERT INTO users (role, first_name, last_name, email, password_hash, phone, street, zip, city, is_guest, guest_claim_hash)
             VALUES (\'customer\', ?, ?, ?, ?, ?, ?, ?, ?, 1, ?)'
        );
        $st->execute([
            $contact['first_name'], $contact['last_name'], $contact['email'],
            password_hash(bin2hex(random_bytes(32)), PASSWORD_BCRYPT, ['cost' => 10]),
            $contact['phone'], $street, $zip, $city, $claimHash,
        ]);
        return (int) $this->db->lastInsertId();
    }

    /** New claim token for an existing guest (the latest sending device may register). */
    public function setGuestClaim(int $id, string $claimHash): void
    {
        $st = $this->db->prepare('UPDATE users SET guest_claim_hash = ? WHERE id = ? AND is_guest = 1');
        $st->execute([$claimHash, $id]);
    }

    /**
     * Turns a guest into a normal customer account (registration on the device
     * that sent the guest request). Keeps the id, so the requests stay attached.
     * @param array<string,?string> $data validated registration fields
     */
    public function convertGuest(int $id, array $data, string $passwordHash): void
    {
        $st = $this->db->prepare(
            'UPDATE users SET first_name = ?, last_name = ?, password_hash = ?,
                    phone = COALESCE(?, phone), company = ?, street = COALESCE(?, street),
                    zip = COALESCE(?, zip), city = COALESCE(?, city),
                    is_guest = 0, guest_claim_hash = NULL
             WHERE id = ? AND is_guest = 1'
        );
        $st->execute([
            $data['first_name'], $data['last_name'], $passwordHash,
            $data['phone'] ?? null, $data['company'] ?? null, $data['street'] ?? null,
            $data['zip'] ?? null, $data['city'] ?? null, $id,
        ]);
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
        $public = array_intersect_key($row, array_flip(self::PUBLIC_FIELDS));
        if (array_key_exists('is_guest', $public)) {
            $public['is_guest'] = (int) $public['is_guest'] === 1;
        }
        return $public;
    }
}
