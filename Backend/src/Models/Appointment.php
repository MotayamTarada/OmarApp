<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use PDO;
use Throwable;

/**
 * Appointments. Customers ask for a slot ("angefragt"); an admin confirms it
 * ("bestaetigt", with an employee), reschedules it, marks it done ("erledigt")
 * or cancels it ("abgesagt"). Times are local Europe/Berlin, "YYYY-MM-DD HH:MM:SS".
 *
 * An employee is never booked twice: while an appointment is open (angefragt
 * or bestaetigt) no other open appointment of the same employee may overlap it.
 * The check runs under a lock on the employee row, so two admins saving at the
 * same moment cannot both pass it.
 */
final class Appointment
{
    /** Statuses that occupy the assigned employee. */
    public const ACTIVE = ['angefragt', 'bestaetigt'];

    /** Status changes an admin may make (same status = other fields only). */
    public const ADMIN_TRANSITIONS = [
        'angefragt'  => ['angefragt', 'bestaetigt', 'abgesagt'],
        'bestaetigt' => ['bestaetigt', 'erledigt', 'abgesagt'],
        'abgesagt'   => ['abgesagt'],
        'erledigt'   => ['erledigt'],
    ];

    private const SELECT = "SELECT a.id, a.request_id, r.request_number, r.title AS request_title, a.customer_id,
            a.employee_id, CASE WHEN e.id IS NULL THEN NULL ELSE CONCAT(e.first_name, ' ', LEFT(e.last_name, 1), '.') END AS employee_name,
            a.title, a.starts_at, a.ends_at, a.status, a.notes, a.created_at, a.updated_at
        FROM appointments a
        LEFT JOIN requests r ON r.id = a.request_id
        LEFT JOIN employees e ON e.id = a.employee_id";

    /** Admin view: adds employee colour, customer contact and the job address. */
    private const ADMIN_SELECT = "SELECT a.id, a.request_id, r.request_number, r.title AS request_title, r.status AS request_status,
            COALESCE(a.inspection_street, r.street) AS street, COALESCE(a.inspection_zip, r.zip) AS zip,
            COALESCE(a.inspection_city, r.city) AS city, a.customer_id, COALESCE(a.inspection_name, CONCAT(c.first_name, ' ', c.last_name)) AS customer_name,
            COALESCE(a.inspection_phone, c.phone) AS customer_phone, a.inspection_email AS customer_email,
            a.employee_id, CASE WHEN e.id IS NULL THEN NULL ELSE CONCAT(e.first_name, ' ', LEFT(e.last_name, 1), '.') END AS employee_name,
            e.calendar_color AS employee_color, a.title, a.starts_at, a.ends_at, a.status, a.notes, a.created_at, a.updated_at
        FROM appointments a
        LEFT JOIN requests r ON r.id = a.request_id
        LEFT JOIN users c ON c.id = a.customer_id
        LEFT JOIN employees e ON e.id = a.employee_id";

    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    public function find(int $id): ?array
    {
        $st = $this->db->prepare(self::SELECT . ' WHERE a.id = ?');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : $row;
    }

    public function findForAdmin(int $id): ?array
    {
        $st = $this->db->prepare(self::ADMIN_SELECT . ' WHERE a.id = ?');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : self::castAdmin($row);
    }

    /** @return list<array<string,mixed>> */
    public function listForCustomer(int $customerId): array
    {
        $st = $this->db->prepare(self::SELECT . ' WHERE a.customer_id = ? ORDER BY a.starts_at DESC, a.id DESC');
        $st->execute([$customerId]);
        return array_map([self::class, 'toCustomer'], $st->fetchAll());
    }

    /** @return list<array<string,mixed>> appointments of one request (admin request page) */
    public function listForRequest(int $requestId): array
    {
        $st = $this->db->prepare(self::ADMIN_SELECT . ' WHERE a.request_id = ? ORDER BY a.starts_at, a.id');
        $st->execute([$requestId]);
        return array_map([self::class, 'castAdmin'], $st->fetchAll());
    }

    /**
     * Admin calendar: everything overlapping the dates (inclusive), optionally
     * for one employee and without cancelled appointments.
     * @return list<array<string,mixed>>
     */
    public function listBetween(string $fromDate, string $toDate, ?int $employeeId = null, bool $withCancelled = true): array
    {
        $sql = self::ADMIN_SELECT . ' WHERE a.starts_at < ? + INTERVAL 1 DAY AND a.ends_at > ?';
        $args = [$toDate, $fromDate];
        if ($employeeId !== null) {
            $sql .= ' AND a.employee_id = ?';
            $args[] = $employeeId;
        }
        if (!$withCancelled) {
            $sql .= " AND a.status <> 'abgesagt'";
        }
        $st = $this->db->prepare($sql . ' ORDER BY a.starts_at, a.id');
        $st->execute($args);
        return array_map([self::class, 'castAdmin'], $st->fetchAll());
    }

    /** Customer request for a slot. Notifies admins. */
    public function request(array $request, int $customerId, string $start, string $end, ?string $notes, bool $inspection = false): array
    {
        $this->db->beginTransaction();
        try {
            if ($inspection) {
                $current = $this->db->prepare('SELECT status FROM requests WHERE id = ? FOR UPDATE');
                $current->execute([$request['id']]);
                if (!in_array($current->fetchColumn(), ['neu', 'angebot_erstellt'], true)) {
                    throw new HttpException('Eine Besichtigung ist vor Annahme eines Angebots möglich.', 409);
                }
            }
            $st = $this->db->prepare("SELECT COUNT(*) FROM appointments WHERE request_id = ? AND status = 'angefragt'");
            $st->execute([$request['id']]);
            if ((int) $st->fetchColumn() >= 3) {
                throw new HttpException('Es sind bereits 3 Terminwünsche offen. Bitte warten Sie auf unsere Bestätigung.', 409);
            }
            $title = $inspection ? "Kostenlose Besichtigung vor Ort · {$request['request_number']}" : "Termin {$request['request_number']}";
            if ($inspection) {
                $active = $this->db->prepare(
                    "SELECT 1 FROM appointments WHERE request_id = ? AND title = ? AND status IN ('angefragt', 'bestaetigt') LIMIT 1"
                );
                $active->execute([$request['id'], $title]);
                if ($active->fetchColumn() !== false) {
                    throw new HttpException('Für diese Anfrage gibt es bereits einen offenen Besichtigungstermin.', 409);
                }
            }
            $this->db->prepare(
                "INSERT INTO appointments (request_id, customer_id, created_by, title, starts_at, ends_at, status, notes)
                 VALUES (?, ?, ?, ?, ?, ?, 'angefragt', ?)"
            )->execute([$request['id'], $customerId, $customerId, mb_substr($title, 0, 200), $start, $end, $notes]);
            $id = (int) $this->db->lastInsertId();
            (new Notification($this->db))->notifyAdmins(
                'appointment_requested',
                $inspection ? $title : "Terminwunsch zu {$request['request_number']}",
                self::formatRange($start, $end),
                "/admin/termine/{$id}"
            );
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
        return self::toCustomer($this->find($id));
    }

    /** Standalone inspection for an authenticated customer, without an offer request. */
    public function requestStandaloneInspection(int $customerId, string $start, string $end, array $data): array
    {
        $title = 'Kostenlose Besichtigung vor Ort';
        $this->db->beginTransaction();
        try {
            $customer = $this->db->prepare('SELECT id FROM users WHERE id = ? FOR UPDATE');
            $customer->execute([$customerId]);
            if ($customer->fetchColumn() === false) {
                throw new HttpException('Kundenkonto nicht gefunden.', 404);
            }
            $duplicate = $this->db->prepare(
                "SELECT id FROM appointments WHERE customer_id = ? AND request_id IS NULL
                    AND inspection_street = ? AND inspection_zip = ? AND inspection_city = ?
                    AND starts_at = ? AND ends_at = ? AND status IN ('angefragt', 'bestaetigt') LIMIT 1"
            );
            $duplicate->execute([$customerId, $data['street'], $data['zip'], $data['city'], $start, $end]);
            $existingId = $duplicate->fetchColumn();
            if ($existingId !== false) {
                $this->db->commit();
                return self::toCustomer($this->find((int) $existingId));
            }
            $open = $this->db->prepare(
                "SELECT COUNT(*) FROM appointments WHERE customer_id = ? AND request_id IS NULL
                    AND inspection_street IS NOT NULL AND status = 'angefragt'"
            );
            $open->execute([$customerId]);
            if ((int) $open->fetchColumn() >= 3) {
                throw new HttpException('Es sind bereits 3 Besichtigungswünsche offen.', 409);
            }
            $this->db->prepare(
                "INSERT INTO appointments (customer_id, created_by, title, starts_at, ends_at, status, notes,
                    inspection_street, inspection_zip, inspection_city)
                 VALUES (?, ?, ?, ?, ?, 'angefragt', ?, ?, ?, ?)"
            )->execute([$customerId, $customerId, $title, $start, $end, $data['notes'], $data['street'], $data['zip'], $data['city']]);
            $id = (int) $this->db->lastInsertId();
            (new Notification($this->db))->notifyAdmins(
                'appointment_requested', $title, self::formatRange($start, $end), "/admin/termine/{$id}"
            );
            $this->db->commit();
        } catch (Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
        return self::toCustomer($this->find($id));
    }

    /** Store guest contact details on the appointment without creating an account. */
    public function requestGuestInspection(string $service, string $start, string $end, array $data): void
    {
        $title = mb_substr("Kostenlose Besichtigung vor Ort · {$service}", 0, 200);
        $this->db->beginTransaction();
        try {
            $this->db->prepare(
                "INSERT INTO appointments (title, starts_at, ends_at, status, notes,
                    inspection_street, inspection_zip, inspection_city, inspection_name, inspection_phone, inspection_email)
                 VALUES (?, ?, ?, 'angefragt', ?, ?, ?, ?, ?, ?, ?)"
            )->execute([
                $title, $start, $end, $data['notes'], $data['street'], $data['zip'], $data['city'],
                $data['name'], $data['phone'], $data['email'],
            ]);
            $id = (int) $this->db->lastInsertId();
            (new Notification($this->db))->notifyAdmins(
                'appointment_requested', $title, self::formatRange($start, $end), "/admin/termine/{$id}"
            );
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /** Customer cancels their own appointment, at least 24 h ahead. */
    public function cancelByCustomer(int $id, int $customerId): array
    {
        $this->db->beginTransaction();
        try {
            $a = $this->lock($id);
            if ($a === null || (int) $a['customer_id'] !== $customerId) {
                throw new HttpException('Termin nicht gefunden.', 404);
            }
            if (!in_array($a['status'], self::ACTIVE, true)) {
                throw new HttpException('Dieser Termin kann nicht mehr abgesagt werden.', 409);
            }
            if (strtotime($a['starts_at']) < time() + 24 * 3600) {
                throw new HttpException('Termine können bis 24 Stunden vorher abgesagt werden. Bitte schreiben Sie uns kurzfristig im Chat.', 409);
            }
            $this->db->prepare("UPDATE appointments SET status = 'abgesagt' WHERE id = ?")->execute([$id]);
            (new Notification($this->db))->notifyAdmins('appointment_cancelled', 'Termin abgesagt', self::formatRange($a['starts_at'], $a['ends_at']), "/admin/termine/{$id}");
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
        return self::toCustomer($this->find($id));
    }

    /** Admin creates an appointment for a request ("bestaetigt" or a proposal "angefragt"). */
    public function createByAdmin(array $request, int $adminId, array $data): array
    {
        $this->db->beginTransaction();
        try {
            if ($data['employee_id'] !== null) {
                $this->assertEmployeeFree($data['employee_id'], $data['starts_at'], $data['ends_at'], 0);
            }
            $this->db->prepare(
                'INSERT INTO appointments (request_id, customer_id, employee_id, created_by, title, starts_at, ends_at, status, notes)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
            )->execute([
                $request['id'], $request['customer_id'], $data['employee_id'], $adminId,
                $data['title'] ?? "Termin {$request['request_number']}", $data['starts_at'], $data['ends_at'], $data['status'], $data['notes'],
            ]);
            $id = (int) $this->db->lastInsertId();
            $this->afterChange($id, null, $data['status'], null);
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
        return $this->findForAdmin($id);
    }

    /**
     * Admin changes time, employee, notes or status. Checks the allowed status
     * changes, the employee's other appointments and that a job is only marked
     * done once it has started. Cancelled and done appointments only take notes.
     */
    public function updateByAdmin(int $id, array $changes): array
    {
        $this->db->beginTransaction();
        try {
            $a = $this->lock($id);
            if ($a === null) {
                throw new HttpException('Termin nicht gefunden.', 404);
            }
            // employee_id and notes may be cleared with null; other fields only change when given.
            $next = array_merge($a, array_filter(
                $changes,
                static fn($v, $k) => $k === 'employee_id' || $k === 'notes' || $v !== null,
                ARRAY_FILTER_USE_BOTH
            ));
            if (!in_array($next['status'], self::ADMIN_TRANSITIONS[$a['status']], true)) {
                throw new HttpException(
                    'Statuswechsel von „' . self::statusLabel($a['status']) . '“ zu „' . self::statusLabel($next['status']) . '“ ist nicht möglich.',
                    409,
                    ['status' => 'Ungültiger Statuswechsel.']
                );
            }
            $timeChanged = $next['starts_at'] !== $a['starts_at'] || $next['ends_at'] !== $a['ends_at'];
            $employeeChanged = (string) $next['employee_id'] !== (string) $a['employee_id'];
            if (!in_array($a['status'], self::ACTIVE, true) && ($timeChanged || $employeeChanged)) {
                throw new HttpException('Abgesagte oder erledigte Termine können nicht mehr verschoben oder neu zugewiesen werden.', 409, ['status' => 'Termin ist abgeschlossen.']);
            }
            if (strtotime($next['ends_at']) <= strtotime($next['starts_at'])) {
                throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['ends_at' => 'Das Ende muss nach dem Beginn liegen.']);
            }
            if ($next['status'] === 'erledigt' && $a['status'] !== 'erledigt' && strtotime($next['starts_at']) > time()) {
                throw new HttpException('Ein Termin kann erst ab seinem Beginn als erledigt markiert werden.', 409, ['status' => 'Termin hat noch nicht begonnen.']);
            }
            if (in_array($next['status'], self::ACTIVE, true) && $next['employee_id'] !== null && ($timeChanged || $employeeChanged || $next['status'] !== $a['status'])) {
                $this->assertEmployeeFree((int) $next['employee_id'], $next['starts_at'], $next['ends_at'], $id);
            }
            $this->db->prepare('UPDATE appointments SET starts_at = ?, ends_at = ?, employee_id = ?, status = ?, notes = ? WHERE id = ?')
                ->execute([$next['starts_at'], $next['ends_at'], $next['employee_id'], $next['status'], $next['notes'], $id]);
            $this->afterChange($id, $a['status'], $next['status'], $timeChanged ? $a : null);
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
        return $this->findForAdmin($id);
    }

    /**
     * Request status and customer notification after confirm, reschedule,
     * completion or cancellation. $old holds the previous times when they changed.
     */
    private function afterChange(int $id, ?string $from, string $to, ?array $old): void
    {
        $a = $this->find($id);
        if ($a['request_id'] !== null && $to === 'bestaetigt' && $from !== 'bestaetigt' && !str_starts_with($a['title'], 'Kostenlose Besichtigung vor Ort · ')) {
            $this->db->prepare("UPDATE requests SET status = 'geplant' WHERE id = ? AND status = 'angenommen'")->execute([$a['request_id']]);
        }
        if ($a['customer_id'] === null) {
            return;
        }
        $range = self::formatRange($a['starts_at'], $a['ends_at']);
        $who = $a['employee_name'] === null ? '' : " · {$a['employee_name']}";
        $before = $old === null ? '' : ' (bisher ' . self::formatRange($old['starts_at'], $old['ends_at']) . ')';

        $notice = null;
        if ($to === 'bestaetigt' && $from !== 'bestaetigt') {
            $notice = ['appointment_confirmed', 'Termin bestätigt', $range . $who . $before];
        } elseif (in_array($to, self::ACTIVE, true) && $from === $to && $old !== null) {
            $notice = ['appointment_rescheduled', 'Termin verschoben', "Neuer Termin: {$range}{$who}{$before}"];
        } elseif ($to === 'erledigt' && $from !== 'erledigt') {
            $notice = ['appointment_completed', 'Termin erledigt', "{$range} wurde als erledigt eingetragen. Vielen Dank!"];
        } elseif ($to === 'abgesagt' && $from !== 'abgesagt') {
            $notice = ['appointment_cancelled', 'Termin abgesagt', "{$range} findet nicht statt."];
        }
        if ($notice !== null) {
            (new Notification($this->db))->notifyUser((int) $a['customer_id'], $notice[0], $notice[1], $notice[2], '/termine');
        }
    }

    /** @throws HttpException 409 when the employee has another open appointment overlapping */
    private function assertEmployeeFree(int $employeeId, string $start, string $end, int $ignoreId): void
    {
        // Serialises bookings per employee until the transaction ends.
        $lock = $this->db->prepare('SELECT first_name, last_name FROM employees WHERE id = ? FOR UPDATE');
        $lock->execute([$employeeId]);
        $employee = $lock->fetch();

        $st = $this->db->prepare(
            "SELECT a.starts_at, a.ends_at, r.request_number FROM appointments a LEFT JOIN requests r ON r.id = a.request_id
             WHERE a.employee_id = ? AND a.status IN ('angefragt', 'bestaetigt') AND a.id <> ? AND a.starts_at < ? AND a.ends_at > ?
             ORDER BY a.starts_at LIMIT 1"
        );
        $st->execute([$employeeId, $ignoreId, $end, $start]);
        $conflict = $st->fetch();
        if ($conflict !== false) {
            $name = $employee === false ? 'Der Mitarbeiter' : "{$employee['first_name']} {$employee['last_name']}";
            $ref = $conflict['request_number'] === null ? '' : " (Anfrage {$conflict['request_number']})";
            throw new HttpException(
                "{$name} ist zu dieser Zeit bereits eingeplant: " . self::formatRange($conflict['starts_at'], $conflict['ends_at']) . "{$ref}. Bitte eine andere Zeit oder einen anderen Mitarbeiter wählen.",
                409,
                ['employee_id' => 'Zeitüberschneidung mit einem anderen Termin.']
            );
        }
    }

    private function lock(int $id): ?array
    {
        $st = $this->db->prepare('SELECT * FROM appointments WHERE id = ? FOR UPDATE');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : $row;
    }

    /** Customer view: no internal ids of other people. */
    public static function toCustomer(array $a): array
    {
        unset($a['customer_id'], $a['employee_id']);
        return $a;
    }

    private static function castAdmin(array $a): array
    {
        foreach (['request_id', 'customer_id', 'employee_id'] as $key) {
            $a[$key] = $a[$key] === null ? null : (int) $a[$key];
        }
        return $a;
    }

    private static function statusLabel(string $status): string
    {
        return ['angefragt' => 'angefragt', 'bestaetigt' => 'bestätigt', 'abgesagt' => 'abgesagt', 'erledigt' => 'erledigt'][$status] ?? $status;
    }

    /** "Mi., 03.12.2026, 08:00–12:00 Uhr" */
    public static function formatRange(string $start, string $end): string
    {
        $days = ['So.', 'Mo.', 'Di.', 'Mi.', 'Do.', 'Fr.', 'Sa.'];
        $s = strtotime($start);
        return $days[(int) date('w', $s)] . ', ' . date('d.m.Y, H:i', $s) . '–' . date('H:i', strtotime($end)) . ' Uhr';
    }
}
