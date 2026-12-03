<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use Brovial\Helpers\Money;
use PDO;

/** Read-only figures and lists for the admin dashboard and customer pages. */
final class AdminStats
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    public function dashboard(): array
    {
        (new Offer($this->db))->expireOverdue();
        (new Invoice($this->db))->markOverdue();

        $byStatus = array_fill_keys(array_keys(ServiceRequest::MANUAL_TRANSITIONS), 0);
        foreach ($this->db->query('SELECT status, COUNT(*) AS c FROM requests GROUP BY status')->fetchAll() as $row) {
            $byStatus[$row['status']] = (int) $row['c'];
        }

        $money = static fn($v) => Money::decimal(Money::fromDecimal((string) ($v ?? '0.00')));
        $revenue = $this->db->query(
            "SELECT
                SUM(CASE WHEN paid_at >= DATE_FORMAT(CURDATE(), '%Y-%m-01') THEN net_total ELSE 0 END) AS month_net,
                SUM(CASE WHEN paid_at >= DATE_FORMAT(CURDATE(), '%Y-%m-01') THEN gross_total ELSE 0 END) AS month_gross,
                SUM(CASE WHEN paid_at >= DATE_FORMAT(CURDATE(), '%Y-01-01') THEN net_total ELSE 0 END) AS year_net
             FROM invoices WHERE status = 'bezahlt'"
        )->fetch();
        $open = $this->db->query(
            "SELECT
                SUM(status = 'offen') AS open_count, SUM(CASE WHEN status = 'offen' THEN gross_total ELSE 0 END) AS open_sum,
                SUM(status = 'ueberfaellig') AS overdue_count, SUM(CASE WHEN status = 'ueberfaellig' THEN gross_total ELSE 0 END) AS overdue_sum
             FROM invoices"
        )->fetch();

        $upcoming = $this->db->query(
            "SELECT a.id, a.request_id, r.request_number, a.title, a.starts_at, a.ends_at, a.status,
                    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
                    CASE WHEN e.id IS NULL THEN NULL ELSE CONCAT(e.first_name, ' ', e.last_name) END AS employee_name
             FROM appointments a
             LEFT JOIN requests r ON r.id = a.request_id
             LEFT JOIN users c ON c.id = a.customer_id
             LEFT JOIN employees e ON e.id = a.employee_id
             WHERE a.status IN ('angefragt', 'bestaetigt') AND a.ends_at >= NOW()
             ORDER BY a.starts_at LIMIT 5"
        )->fetchAll();

        $recent = $this->db->query(
            "SELECT r.id, r.request_number, r.title, r.status, r.created_at, CONCAT(u.first_name, ' ', u.last_name) AS customer_name
             FROM requests r JOIN users u ON u.id = r.customer_id
             ORDER BY r.created_at DESC, r.id DESC LIMIT 5"
        )->fetchAll();

        $count = fn(string $sql) => (int) $this->db->query($sql)->fetchColumn();

        return [
            'requests' => [
                'by_status'   => $byStatus,
                'open'        => $byStatus['neu'],
                'in_progress' => $byStatus['angenommen'] + $byStatus['geplant'] + $byStatus['in_arbeit'],
            ],
            'offers' => [
                'awaiting_answer' => $count("SELECT COUNT(*) FROM offers WHERE status = 'gesendet'"),
                'drafts'          => $count("SELECT COUNT(*) FROM offers WHERE status = 'entwurf'"),
            ],
            'revenue' => [
                'month_net'   => $money($revenue['month_net']),
                'month_gross' => $money($revenue['month_gross']),
                'year_net'    => $money($revenue['year_net']),
            ],
            'invoices' => [
                'open_count'    => (int) ($open['open_count'] ?? 0),
                'open_sum'      => $money($open['open_sum']),
                'overdue_count' => (int) ($open['overdue_count'] ?? 0),
                'overdue_sum'   => $money($open['overdue_sum']),
            ],
            'appointments' => [
                'next_7_days' => $count("SELECT COUNT(*) FROM appointments WHERE status = 'bestaetigt' AND starts_at >= NOW() AND starts_at < NOW() + INTERVAL 7 DAY"),
                'requested'   => $count("SELECT COUNT(*) FROM appointments WHERE status = 'angefragt' AND ends_at >= NOW()"),
                'upcoming'    => $upcoming,
            ],
            'unread_messages' => $count(
                "SELECT COUNT(*) FROM messages m JOIN users s ON s.id = m.sender_id WHERE m.read_at IS NULL AND s.role = 'customer'"
            ),
            'recent_requests' => $recent,
            'reviews'         => (new Review($this->db))->summary(),
        ];
    }

    /** @return array{items:list<array<string,mixed>>,total:int} customers, newest first, optional search */
    public function customers(?string $search, int $page, int $perPage): array
    {
        $where = "WHERE u.role = 'customer'";
        $params = [];
        if ($search !== null) {
            $where .= ' AND (u.first_name LIKE :q1 OR u.last_name LIKE :q2 OR u.email LIKE :q3 OR u.city LIKE :q4 OR u.company LIKE :q5)';
            $like = '%' . strtr($search, ['\\' => '\\\\', '%' => '\\%', '_' => '\\_']) . '%';
            $params = ['q1' => $like, 'q2' => $like, 'q3' => $like, 'q4' => $like, 'q5' => $like];
        }
        $count = $this->db->prepare("SELECT COUNT(*) FROM users u {$where}");
        $count->execute($params);

        $st = $this->db->prepare(
            "SELECT u.id, u.first_name, u.last_name, u.email, u.phone, u.company, u.city, u.is_active, u.is_guest, u.created_at,
                    (SELECT COUNT(*) FROM requests r WHERE r.customer_id = u.id) AS request_count,
                    (SELECT MAX(r.created_at) FROM requests r WHERE r.customer_id = u.id) AS last_request_at
             FROM users u {$where}
             ORDER BY u.created_at DESC, u.id DESC LIMIT :limit OFFSET :offset"
        );
        foreach ($params as $k => $v) {
            $st->bindValue($k, $v);
        }
        $st->bindValue('limit', $perPage, PDO::PARAM_INT);
        $st->bindValue('offset', ($page - 1) * $perPage, PDO::PARAM_INT);
        $st->execute();
        $items = array_map(static function (array $c): array {
            $c['request_count'] = (int) $c['request_count'];
            $c['is_active'] = (int) $c['is_active'] === 1;
            $c['is_guest'] = (int) $c['is_guest'] === 1;
            return $c;
        }, $st->fetchAll());
        return ['items' => $items, 'total' => (int) $count->fetchColumn()];
    }

    /** Customer with contact data, requests and invoice totals, or null. */
    public function customer(int $id): ?array
    {
        $st = $this->db->prepare(
            "SELECT id, first_name, last_name, email, phone, company, street, zip, city, is_active, is_guest, last_login_at, created_at
             FROM users WHERE id = ? AND role = 'customer'"
        );
        $st->execute([$id]);
        $customer = $st->fetch();
        if ($customer === false) {
            return null;
        }
        $customer['is_active'] = (int) $customer['is_active'] === 1;
        $customer['is_guest'] = (int) $customer['is_guest'] === 1;

        $st = $this->db->prepare(
            'SELECT id, request_number, title, status, city, created_at FROM requests WHERE customer_id = ? ORDER BY created_at DESC, id DESC'
        );
        $st->execute([$id]);
        $customer['requests'] = $st->fetchAll();

        $st = $this->db->prepare(
            "SELECT COALESCE(SUM(CASE WHEN status = 'bezahlt' THEN gross_total END), 0) AS paid,
                    COALESCE(SUM(CASE WHEN status IN ('offen', 'ueberfaellig') THEN gross_total END), 0) AS outstanding
             FROM invoices WHERE customer_id = ?"
        );
        $st->execute([$id]);
        $totals = $st->fetch();
        $customer['invoices'] = [
            'paid'        => Money::decimal(Money::fromDecimal((string) $totals['paid'])),
            'outstanding' => Money::decimal(Money::fromDecimal((string) $totals['outstanding'])),
        ];
        return $customer;
    }
}
