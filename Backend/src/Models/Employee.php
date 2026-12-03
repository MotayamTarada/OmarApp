<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Money;
use PDO;
use Throwable;

/**
 * Employees (calendar resources). Employees with appointments are never
 * deleted, only deactivated; deactivation is refused while open appointments
 * lie ahead, and it also disables the employee's own login, if any.
 */
final class Employee
{
    private const SELECT = "SELECT e.id, e.user_id, e.first_name, e.last_name, e.email, e.phone, e.position, e.hourly_rate,
            e.calendar_color, e.is_active, e.created_at, e.updated_at,
            (SELECT COUNT(*) FROM appointments a WHERE a.employee_id = e.id) AS appointment_count,
            (SELECT COUNT(*) FROM appointments a WHERE a.employee_id = e.id AND a.status IN ('angefragt', 'bestaetigt') AND a.ends_at > NOW()) AS upcoming_count
        FROM employees e";

    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /** @param 'active'|'inactive'|'all' $filter */
    public function list(string $filter): array
    {
        $where = ['active' => ' WHERE e.is_active = 1', 'inactive' => ' WHERE e.is_active = 0', 'all' => ''][$filter];
        $rows = $this->db->query(self::SELECT . $where . ' ORDER BY e.is_active DESC, e.last_name, e.first_name, e.id')->fetchAll();
        return array_map([self::class, 'cast'], $rows);
    }

    public function find(int $id): ?array
    {
        $st = $this->db->prepare(self::SELECT . ' WHERE e.id = ?');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : self::cast($row);
    }

    /** Detail with the next open appointments. */
    public function detail(int $id): ?array
    {
        $employee = $this->find($id);
        if ($employee === null) {
            return null;
        }
        $st = $this->db->prepare(
            "SELECT a.id, a.request_id, r.request_number, a.title, a.starts_at, a.ends_at, a.status,
                    CONCAT(c.first_name, ' ', c.last_name) AS customer_name, r.city
             FROM appointments a
             LEFT JOIN requests r ON r.id = a.request_id
             LEFT JOIN users c ON c.id = a.customer_id
             WHERE a.employee_id = ? AND a.status IN ('angefragt', 'bestaetigt') AND a.ends_at > NOW()
             ORDER BY a.starts_at LIMIT 20"
        );
        $st->execute([$id]);
        $employee['upcoming'] = $st->fetchAll();
        return $employee;
    }

    /** @param array<string,mixed> $data validated fields */
    public function create(array $data): array
    {
        $this->assertEmailFree($data['email'], 0);
        $this->db->prepare(
            'INSERT INTO employees (first_name, last_name, email, phone, position, hourly_rate, calendar_color, is_active)
             VALUES (?, ?, ?, ?, ?, ?, ?, 1)'
        )->execute(self::values($data));
        return $this->find((int) $this->db->lastInsertId());
    }

    public function update(int $id, array $data): array
    {
        if ($this->find($id) === null) {
            throw new HttpException('Mitarbeiter nicht gefunden.', 404);
        }
        $this->assertEmailFree($data['email'], $id);
        $this->db->prepare(
            'UPDATE employees SET first_name = ?, last_name = ?, email = ?, phone = ?, position = ?, hourly_rate = ?, calendar_color = ? WHERE id = ?'
        )->execute([...self::values($data), $id]);
        return $this->find($id);
    }

    public function setActive(int $id, bool $active): array
    {
        $this->db->beginTransaction();
        try {
            $st = $this->db->prepare('SELECT id, user_id FROM employees WHERE id = ? FOR UPDATE');
            $st->execute([$id]);
            $row = $st->fetch();
            if ($row === false) {
                throw new HttpException('Mitarbeiter nicht gefunden.', 404);
            }
            if (!$active) {
                $open = $this->db->prepare("SELECT COUNT(*) FROM appointments WHERE employee_id = ? AND status IN ('angefragt', 'bestaetigt') AND ends_at > NOW()");
                $open->execute([$id]);
                $count = (int) $open->fetchColumn();
                if ($count > 0) {
                    $text = $count === 1 ? 'einen anstehenden Termin' : "{$count} anstehende Termine";
                    throw new HttpException("Der Mitarbeiter hat noch {$text}. Bitte die Termine zuerst einem anderen Mitarbeiter zuweisen oder absagen.", 409, ['is_active' => 'Anstehende Termine vorhanden.']);
                }
            }
            $this->db->prepare('UPDATE employees SET is_active = ? WHERE id = ?')->execute([$active ? 1 : 0, $id]);
            if ($row['user_id'] !== null) {
                // The employee's own login follows (Auth rejects inactive users on every request).
                $this->db->prepare("UPDATE users SET is_active = ? WHERE id = ? AND role = 'employee'")->execute([$active ? 1 : 0, $row['user_id']]);
            }
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
        return $this->find($id);
    }

    /** Hard delete, only for employees who never had an appointment and have no login. */
    public function delete(int $id): void
    {
        $this->db->beginTransaction();
        try {
            $st = $this->db->prepare('SELECT id, user_id FROM employees WHERE id = ? FOR UPDATE');
            $st->execute([$id]);
            $row = $st->fetch();
            if ($row === false) {
                throw new HttpException('Mitarbeiter nicht gefunden.', 404);
            }
            $count = $this->db->prepare('SELECT COUNT(*) FROM appointments WHERE employee_id = ?');
            $count->execute([$id]);
            if ((int) $count->fetchColumn() > 0) {
                throw new HttpException('Mitarbeiter mit Terminen können nicht gelöscht werden, damit die Terminhistorie erhalten bleibt. Bitte stattdessen deaktivieren.', 409);
            }
            if ($row['user_id'] !== null) {
                throw new HttpException('Mitarbeiter mit eigenem Login können nicht gelöscht werden. Bitte stattdessen deaktivieren.', 409);
            }
            $this->db->prepare('DELETE FROM employees WHERE id = ?')->execute([$id]);
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    private function assertEmailFree(?string $email, int $ignoreId): void
    {
        if ($email === null) {
            return;
        }
        $st = $this->db->prepare('SELECT COUNT(*) FROM employees WHERE email = ? AND id <> ?');
        $st->execute([$email, $ignoreId]);
        if ((int) $st->fetchColumn() > 0) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 409, ['email' => 'Diese E-Mail-Adresse gehört bereits zu einem anderen Mitarbeiter.']);
        }
    }

    private static function values(array $d): array
    {
        return [
            $d['first_name'], $d['last_name'], $d['email'], $d['phone'], $d['position'],
            $d['hourly_rate'] === null ? null : Money::decimal($d['hourly_rate']),
            $d['calendar_color'],
        ];
    }

    private static function cast(array $e): array
    {
        $e['id'] = (int) $e['id'];
        $e['has_login'] = $e['user_id'] !== null;
        unset($e['user_id']);
        $e['is_active'] = (int) $e['is_active'] === 1;
        $e['appointment_count'] = (int) $e['appointment_count'];
        $e['upcoming_count'] = (int) $e['upcoming_count'];
        return $e;
    }
}
