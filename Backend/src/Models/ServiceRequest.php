<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use PDO;
use Throwable;

/** Customer requests (table `requests`) with their services, answers and media. */
final class ServiceRequest
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /**
     * Saves a validated request (see RequestValidator) in one transaction and
     * notifies all active admins. Returns the new id.
     */
    public function create(int $customerId, array $data): int
    {
        $title = $data['title'] ?? null;
        if ($title === null) {
            $title = mb_substr(implode(', ', array_column($data['services'], 'name')), 0, 200, 'UTF-8');
        }

        $this->db->beginTransaction();
        try {
            // Unique placeholder first; the readable number needs the new id.
            $st = $this->db->prepare(
                'INSERT INTO requests (request_number, customer_id, title, description, street, zip, city, preferred_date, status)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, \'neu\')'
            );
            $st->execute([
                'TMP-' . bin2hex(random_bytes(8)),
                $customerId,
                $title,
                $data['description'],
                $data['street'],
                $data['zip'],
                $data['city'],
                $data['preferred_date'],
            ]);
            $id = (int) $this->db->lastInsertId();
            $number = sprintf('BR-%s-%06d', date('Y'), $id);
            $this->db->prepare('UPDATE requests SET request_number = ? WHERE id = ?')->execute([$number, $id]);

            $insService = $this->db->prepare('INSERT INTO request_services (request_id, service_id, note) VALUES (?, ?, ?)');
            $insAnswer = $this->db->prepare(
                'INSERT INTO request_answers (request_id, question_id, option_id, value_text, value_number, value_bool, value_date, unit)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
            );
            foreach ($data['services'] as $service) {
                $insService->execute([$id, $service['service_id'], $service['note']]);
                foreach ($service['answers'] as $a) {
                    $insAnswer->execute([
                        $id,
                        $a['question_id'],
                        $a['option_id'] ?? null,
                        $a['value_text'] ?? null,
                        isset($a['value_number']) ? number_format($a['value_number'], 2, '.', '') : null,
                        $a['value_bool'] ?? null,
                        $a['value_date'] ?? null,
                        $a['unit'] ?? null,
                    ]);
                }
            }

            $this->db->prepare(
                "INSERT INTO notifications (user_id, type, title, body, link)
                 SELECT id, 'request_created', ?, ?, ? FROM users WHERE role = 'admin' AND is_active = 1"
            )->execute([
                "Neue Anfrage {$number}",
                $title,
                "/admin/anfragen/{$id}",
            ]);

            $this->db->commit();
            return $id;
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /** @return array{items:list<array<string,mixed>>,total:int} newest first */
    public function listForCustomer(int $customerId, int $page, int $perPage): array
    {
        $st = $this->db->prepare('SELECT COUNT(*) FROM requests WHERE customer_id = ?');
        $st->execute([$customerId]);
        $total = (int) $st->fetchColumn();

        $st = $this->db->prepare(
            "SELECT r.id, r.request_number, r.title, r.status, r.city, r.preferred_date, r.created_at, r.updated_at,
                    (SELECT COUNT(*) FROM messages m JOIN users s ON s.id = m.sender_id
                      WHERE m.request_id = r.id AND m.read_at IS NULL AND s.role <> 'customer') AS unread_messages
             FROM requests r WHERE r.customer_id = :customer
             ORDER BY r.created_at DESC, r.id DESC
             LIMIT :limit OFFSET :offset"
        );
        $st->bindValue('customer', $customerId, PDO::PARAM_INT);
        $st->bindValue('limit', $perPage, PDO::PARAM_INT);
        $st->bindValue('offset', ($page - 1) * $perPage, PDO::PARAM_INT);
        $st->execute();
        $items = $st->fetchAll();

        $services = $this->servicesFor(array_column($items, 'id'));
        foreach ($items as &$item) {
            $item['services'] = $services[$item['id']] ?? [];
        }
        unset($item);

        return ['items' => $items, 'total' => $total];
    }

    /** Full request, or null if it does not exist or belongs to someone else. */
    public function findForCustomer(int $id, int $customerId): ?array
    {
        $request = $this->load($id);
        if ($request === null || (int) $request['customer_id'] !== $customerId) {
            return null;
        }
        unset($request['customer_id']);
        // Rating: once per request, after completion.
        $request['review'] = (new Review($this->db))->forRequest($id);
        $request['can_review'] = $request['status'] === 'abgeschlossen' && $request['review'] === null;
        return $request;
    }

    /** Admin view: full request plus customer contact data. */
    public function findForAdmin(int $id): ?array
    {
        $request = $this->load($id);
        if ($request === null) {
            return null;
        }
        $st = $this->db->prepare('SELECT id, first_name, last_name, email, phone, company, street, zip, city, is_guest FROM users WHERE id = ?');
        $st->execute([$request['customer_id']]);
        $request['customer'] = $st->fetch() ?: null;
        if ($request['customer'] !== null) {
            $request['customer']['is_guest'] = (int) $request['customer']['is_guest'] === 1;
        }
        unset($request['customer_id']);
        $request['offers'] = (new Offer($this->db))->listForRequest($id);
        $request['appointments'] = (new Appointment($this->db))->listForRequest($id);
        $request['invoices'] = (new Invoice($this->db))->listForRequest($id);
        $request['review'] = (new Review($this->db))->forRequest($id);
        return $request;
    }

    /**
     * Admin list of all requests, newest first, optional status filter.
     * @return array{items:list<array<string,mixed>>,total:int}
     */
    public function listAll(?string $status, int $page, int $perPage): array
    {
        $where = $status === null ? '' : 'WHERE r.status = :status';
        $count = $this->db->prepare("SELECT COUNT(*) FROM requests r {$where}");
        if ($status !== null) {
            $count->bindValue('status', $status);
        }
        $count->execute();

        $st = $this->db->prepare(
            "SELECT r.id, r.request_number, r.title, r.status, r.city, r.preferred_date, r.created_at, r.updated_at,
                    CONCAT(u.first_name, ' ', u.last_name) AS customer_name, u.is_guest AS customer_is_guest,
                    (SELECT COUNT(*) FROM offers o WHERE o.request_id = r.id) AS offer_count,
                    (SELECT COUNT(*) FROM messages m JOIN users s ON s.id = m.sender_id
                      WHERE m.request_id = r.id AND m.read_at IS NULL AND s.role = 'customer') AS unread_messages
             FROM requests r JOIN users u ON u.id = r.customer_id
             {$where}
             ORDER BY r.created_at DESC, r.id DESC LIMIT :limit OFFSET :offset"
        );
        if ($status !== null) {
            $st->bindValue('status', $status);
        }
        $st->bindValue('limit', $perPage, PDO::PARAM_INT);
        $st->bindValue('offset', ($page - 1) * $perPage, PDO::PARAM_INT);
        $st->execute();
        $items = $st->fetchAll();
        $services = $this->servicesFor(array_column($items, 'id'));
        foreach ($items as &$item) {
            $item['services'] = $services[$item['id']] ?? [];
            $item['offer_count'] = (int) $item['offer_count'];
            $item['customer_is_guest'] = (int) $item['customer_is_guest'] === 1;
            $item['unread_messages'] = (int) $item['unread_messages'];
        }
        unset($item);
        return ['items' => $items, 'total' => (int) $count->fetchColumn()];
    }

    private function load(int $id): ?array
    {
        $st = $this->db->prepare(
            'SELECT id, customer_id, request_number, title, description, street, zip, city, preferred_date, status, created_at, updated_at
             FROM requests WHERE id = ?'
        );
        $st->execute([$id]);
        $request = $st->fetch();
        if ($request === false) {
            return null;
        }

        $services = $this->servicesFor([$id])[$id] ?? [];
        $answers = $this->answersFor($id);
        foreach ($services as &$service) {
            $service['answers'] = $answers[$service['id']] ?? [];
        }
        unset($service);
        $request['services'] = $services;

        $request['media'] = (new RequestMedia($this->db))->listForRequest($id);

        return $request;
    }

    /**
     * Manual status changes by an admin. The automatic ones happen elsewhere:
     * neu → angebot_erstellt (offer sent), → angenommen (offer accepted),
     * angenommen → geplant (appointment confirmed).
     */
    public const MANUAL_TRANSITIONS = [
        'neu'              => ['storniert'],
        'angebot_erstellt' => ['storniert'],
        'angenommen'       => ['geplant', 'in_arbeit', 'storniert'],
        'geplant'          => ['in_arbeit', 'storniert'],
        'in_arbeit'        => ['abgeschlossen', 'storniert'],
        'abgeschlossen'    => [],
        'storniert'        => [],
    ];

    /**
     * Admin changes the status. Cancelling also expires open offers and cancels
     * open appointments. The customer is notified.
     * @throws \Brovial\Helpers\HttpException 404 / 409
     */
    public function setStatusByAdmin(int $id, string $status): void
    {
        $this->db->beginTransaction();
        try {
            $st = $this->db->prepare('SELECT id, customer_id, status, request_number FROM requests WHERE id = ? FOR UPDATE');
            $st->execute([$id]);
            $request = $st->fetch();
            if ($request === false) {
                throw new \Brovial\Helpers\HttpException('Anfrage nicht gefunden.', 404);
            }
            $allowed = self::MANUAL_TRANSITIONS[$request['status']] ?? [];
            if (!in_array($status, $allowed, true)) {
                throw new \Brovial\Helpers\HttpException(
                    "Der Status kann nicht von „{$request['status']}“ zu „{$status}“ geändert werden.",
                    409,
                    ['status' => $allowed === [] ? 'Diese Anfrage ist bereits abgeschlossen oder storniert.' : 'Erlaubt: ' . implode(', ', $allowed) . '.']
                );
            }
            $this->db->prepare('UPDATE requests SET status = ? WHERE id = ?')->execute([$status, $id]);
            if ($status === 'storniert') {
                $this->db->prepare("UPDATE offers SET status = 'abgelaufen' WHERE request_id = ? AND status IN ('entwurf', 'gesendet')")->execute([$id]);
                $this->db->prepare("UPDATE appointments SET status = 'abgesagt' WHERE request_id = ? AND status IN ('angefragt', 'bestaetigt')")->execute([$id]);
            }
            $texts = [
                'geplant'       => 'ist eingeplant.',
                'in_arbeit'     => 'ist jetzt in Arbeit.',
                'abgeschlossen' => 'ist abgeschlossen. Wir freuen uns über Ihre Bewertung!',
                'storniert'     => 'wurde storniert.',
            ];
            (new Notification($this->db))->notifyUser(
                (int) $request['customer_id'],
                'request_status',
                "Ihre Anfrage {$request['request_number']} {$texts[$status]}",
                null,
                "/anfragen/{$id}"
            );
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /** Owner and status of a request (for access checks), or null if it does not exist. */
    public function ownerAndStatus(int $id): ?array
    {
        $st = $this->db->prepare('SELECT id, customer_id, status, request_number FROM requests WHERE id = ?');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : $row;
    }

    /**
     * @param int[] $requestIds
     * @return array<int,list<array{id:int,name:string,icon:string,note:?string}>>
     */
    private function servicesFor(array $requestIds): array
    {
        if ($requestIds === []) {
            return [];
        }
        $in = implode(',', array_fill(0, count($requestIds), '?'));
        $st = $this->db->prepare(
            "SELECT rs.request_id, s.id, s.name, s.icon, rs.note
             FROM request_services rs JOIN services s ON s.id = rs.service_id
             WHERE rs.request_id IN ({$in})
             ORDER BY rs.request_id, s.sort_order, s.id"
        );
        $st->execute(array_values($requestIds));
        $result = [];
        foreach ($st->fetchAll() as $row) {
            $requestId = $row['request_id'];
            unset($row['request_id']);
            $result[$requestId][] = $row;
        }
        return $result;
    }

    /**
     * Answers grouped by service, in question order. Choice answers carry the
     * selected options; other types carry a typed "value".
     * @return array<int,list<array<string,mixed>>>
     */
    private function answersFor(int $requestId): array
    {
        $st = $this->db->prepare(
            'SELECT ra.question_id, q.service_id, q.label, q.field_type, ra.unit,
                    ra.option_id, o.label AS option_label,
                    ra.value_text, ra.value_number, ra.value_bool, ra.value_date
             FROM request_answers ra
             JOIN questions q ON q.id = ra.question_id
             LEFT JOIN question_options o ON o.id = ra.option_id
             WHERE ra.request_id = ?
             ORDER BY q.service_id, q.sort_order, q.id, o.sort_order, o.id'
        );
        $st->execute([$requestId]);

        $byQuestion = [];
        foreach ($st->fetchAll() as $row) {
            $qid = $row['question_id'];
            if (!isset($byQuestion[$qid])) {
                $byQuestion[$qid] = [
                    'service_id'  => $row['service_id'],
                    'question_id' => $qid,
                    'label'       => $row['label'],
                    'field_type'  => $row['field_type'],
                    'unit'        => $row['unit'],
                    'unit_label'  => $row['unit'] !== null ? Question::UNIT_LABELS[$row['unit']] : null,
                    'value'       => self::typedValue($row),
                    'options'     => [],
                ];
            }
            if ($row['option_id'] !== null) {
                $byQuestion[$qid]['options'][] = ['id' => $row['option_id'], 'label' => $row['option_label']];
            }
        }

        $byService = [];
        foreach ($byQuestion as $answer) {
            $serviceId = $answer['service_id'];
            unset($answer['service_id']);
            $byService[$serviceId][] = $answer;
        }
        return $byService;
    }

    /** @return float|bool|string|null */
    private static function typedValue(array $row)
    {
        switch ($row['field_type']) {
            case 'number':
                return $row['value_number'] !== null ? (float) $row['value_number'] : null;
            case 'boolean':
                return $row['value_bool'] !== null ? (int) $row['value_bool'] === 1 : null;
            case 'date':
                return $row['value_date'];
            case 'text':
            case 'textarea':
                return $row['value_text'];
            default:
                return null; // choices: see "options"
        }
    }
}
