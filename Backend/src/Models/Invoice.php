<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Config;
use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\InvoicePdf;
use Brovial\Helpers\Money;
use PDO;
use RuntimeException;
use Throwable;

/**
 * Invoices. Numbers are sequential per year (RE-2026-00001) and allocated
 * under a lock, so two invoices can never get the same number. The PDF is
 * rendered once at creation and stored outside the web root, so the issued
 * document never changes afterwards.
 *
 * Status: offen → bezahlt | storniert; offen → ueberfaellig after the due date.
 * Cancelling (from offen, ueberfaellig or bezahlt) issues a Stornorechnung:
 * a separate invoice (status "storno") with the next number, a reference to
 * the original (cancels_invoice_id) and every line and amount negated. The
 * original keeps its number and document and becomes "storniert".
 */
final class Invoice
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /** Open invoices past their due date become "ueberfaellig" (lazy, before reads). */
    public function markOverdue(): void
    {
        $this->db->exec("UPDATE invoices SET status = 'ueberfaellig' WHERE status = 'offen' AND due_date < CURDATE()");
    }

    /**
     * @param array $request  id, customer_id, request_number, street, zip, city
     * @param array $data     items (cents), totals (cents), discount_percent, issue_date, service_date, due_date, notes, offer_id
     */
    public function create(array $request, int $adminId, array $data): int
    {
        $pdfAbsolute = null;
        $this->db->beginTransaction();
        try {
            $number = $this->nextNumber(substr($data['issue_date'], 0, 4));

            $this->db->prepare(
                "INSERT INTO invoices (invoice_number, request_id, offer_id, customer_id, created_by, status, issue_date, due_date,
                    subtotal, discount_amount, net_total, vat_rate, vat_amount, gross_total, service_date, discount_percent, notes)
                 VALUES (?, ?, ?, ?, ?, 'offen', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
            )->execute([
                $number, $request['id'], $data['offer_id'], $request['customer_id'], $adminId,
                $data['issue_date'], $data['due_date'],
                Money::decimal($data['subtotal']), Money::decimal($data['discount_amount']), Money::decimal($data['net_total']),
                Money::decimal($data['vat_rate']), Money::decimal($data['vat_amount']), Money::decimal($data['gross_total']),
                $data['service_date'], Money::decimal($data['discount_percent']), $data['notes'],
            ]);
            $id = (int) $this->db->lastInsertId();

            $insert = $this->db->prepare(
                'INSERT INTO invoice_items (invoice_id, service_id, position, item_type, description, quantity, unit, unit_price, total)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
            );
            foreach ($data['items'] as $item) {
                $insert->execute([
                    $id, $item['service_id'], $item['position'], $item['item_type'], $item['description'],
                    Money::decimal($item['quantity']), $item['unit'], Money::decimal($item['unit_price']), Money::decimal($item['total']),
                ]);
            }

            // Render and store the PDF inside the transaction: no invoice without its document.
            $pdfAbsolute = $this->storePdf($id, $request);

            (new Notification($this->db))->notifyUser(
                (int) $request['customer_id'],
                'invoice_created',
                "Neue Rechnung {$number}",
                'Betrag: ' . Money::format($data['gross_total']) . ', fällig am ' . date('d.m.Y', strtotime($data['due_date'])) . '.',
                "/rechnungen/{$id}"
            );
            $this->db->commit();
            return $id;
        } catch (Throwable $e) {
            $this->db->rollBack();
            if ($pdfAbsolute !== null && is_file($pdfAbsolute)) {
                unlink($pdfAbsolute);
            }
            throw $e;
        }
    }

    /**
     * Cancels an invoice and issues its Stornorechnung. Returns the storno's id.
     * @throws HttpException 404 / 409
     */
    public function cancel(int $id, int $adminId, ?string $reason): int
    {
        $pdfAbsolute = null;
        $this->db->beginTransaction();
        try {
            $st = $this->db->prepare('SELECT * FROM invoices WHERE id = ? FOR UPDATE');
            $st->execute([$id]);
            $original = $st->fetch();
            if ($original === false) {
                throw new HttpException('Rechnung nicht gefunden.', 404);
            }
            if (!in_array($original['status'], ['offen', 'ueberfaellig', 'bezahlt'], true)) {
                throw new HttpException(self::lockedText($original['status']), 409);
            }
            $number = $this->nextNumber(date('Y'));
            $neg = static fn(string $decimal): string => Money::decimal(-Money::fromDecimal($decimal));
            $today = date('Y-m-d');
            $this->db->prepare(
                "INSERT INTO invoices (invoice_number, request_id, offer_id, cancels_invoice_id, customer_id, created_by, status, issue_date, due_date,
                    subtotal, discount_amount, net_total, vat_rate, vat_amount, gross_total, service_date, discount_percent, notes, cancel_reason)
                 VALUES (?, ?, NULL, ?, ?, ?, 'storno', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL, ?)"
            )->execute([
                $number, $original['request_id'], $id, $original['customer_id'], $adminId, $today, $today,
                $neg($original['subtotal']), $neg($original['discount_amount']), $neg($original['net_total']),
                $original['vat_rate'], $neg($original['vat_amount']), $neg($original['gross_total']),
                $original['service_date'] ?? $original['issue_date'], $original['discount_percent'], $reason,
            ]);
            $stornoId = (int) $this->db->lastInsertId();
            $this->db->prepare(
                'INSERT INTO invoice_items (invoice_id, service_id, position, item_type, description, quantity, unit, unit_price, total)
                 SELECT ?, service_id, position, item_type, description, -quantity, unit, unit_price, -total
                 FROM invoice_items WHERE invoice_id = ? ORDER BY position, id'
            )->execute([$stornoId, $id]);
            $this->db->prepare("UPDATE invoices SET status = 'storniert' WHERE id = ?")->execute([$id]);

            $st = $this->db->prepare('SELECT id, customer_id, request_number, street, zip, city FROM requests WHERE id = ?');
            $st->execute([$original['request_id']]);
            $pdfAbsolute = $this->storePdf($stornoId, $st->fetch());

            (new Notification($this->db))->notifyUser(
                (int) $original['customer_id'],
                'invoice_cancelled',
                "Rechnung {$original['invoice_number']} storniert",
                "Stornorechnung {$number} über " . Money::format(-Money::fromDecimal($original['gross_total'])) . '.',
                "/rechnungen/{$stornoId}"
            );
            $this->db->commit();
            return $stornoId;
        } catch (Throwable $e) {
            $this->db->rollBack();
            if ($pdfAbsolute !== null && is_file($pdfAbsolute)) {
                unlink($pdfAbsolute);
            }
            throw $e;
        }
    }

    /** Next number of the year's sequence (RE-2026-00042); call inside a transaction. */
    private function nextNumber(string $year): string
    {
        $st = $this->db->prepare('SELECT invoice_number FROM invoices WHERE invoice_number LIKE ? ORDER BY invoice_number DESC LIMIT 1 FOR UPDATE');
        $st->execute(["RE-{$year}-%"]);
        $last = $st->fetchColumn();
        return sprintf('RE-%s-%05d', $year, $last === false ? 1 : (int) substr((string) $last, 8) + 1);
    }

    /** Renders and stores the PDF of an invoice; returns the absolute path. */
    private function storePdf(int $id, array $request): string
    {
        $invoice = $this->find($id);
        $st = $this->db->prepare('SELECT first_name, last_name, company, street, zip, city FROM users WHERE id = ?');
        $st->execute([$request['customer_id']]);
        $customer = $st->fetch() ?: [];
        // Billing address: the customer's own address, else the address of the job.
        if (empty($customer['street']) || empty($customer['zip']) || empty($customer['city'])) {
            $customer = array_merge($customer, ['street' => $request['street'], 'zip' => $request['zip'], 'city' => $request['city']]);
        }
        $relative = sprintf('%s-%s.pdf', $invoice['invoice_number'], bin2hex(random_bytes(8)));
        $absolute = self::pdfPath($relative);
        if (file_put_contents($absolute, InvoicePdf::render($invoice, $customer, Config::get('company'))) === false) {
            throw new RuntimeException("Cannot write invoice PDF {$absolute}");
        }
        $this->db->prepare('UPDATE invoices SET pdf_path = ? WHERE id = ?')->execute([$relative, $id]);
        return $absolute;
    }

    private static function lockedText(string $status): string
    {
        return match ($status) {
            'bezahlt' => 'Die Rechnung ist bereits bezahlt.',
            'storniert' => 'Die Rechnung ist bereits storniert.',
            'storno' => 'Eine Stornorechnung kann weder bezahlt noch storniert werden.',
            default => 'Die Rechnung kann in diesem Status nicht geändert werden.',
        };
    }

    /** Invoices and storno documents of one request (admin request page). */
    public function listForRequest(int $requestId): array
    {
        $st = $this->db->prepare(self::LIST_SELECT . ' WHERE i.request_id = ? ORDER BY i.issue_date, i.id');
        $st->execute([$requestId]);
        return $st->fetchAll();
    }

    private const LIST_SELECT = "SELECT i.id, i.invoice_number, i.request_id, r.request_number, CONCAT(u.first_name, ' ', u.last_name) AS customer_name,
            i.status, i.issue_date, i.due_date, i.gross_total, i.paid_at, i.cancels_invoice_id, o.invoice_number AS cancels_number,
            s.id AS cancelled_by_id, s.invoice_number AS cancelled_by_number
        FROM invoices i
        JOIN requests r ON r.id = i.request_id
        JOIN users u ON u.id = i.customer_id
        LEFT JOIN invoices o ON o.id = i.cancels_invoice_id
        LEFT JOIN invoices s ON s.cancels_invoice_id = i.id";

    public function find(int $id): ?array
    {
        $st = $this->db->prepare(
            'SELECT i.id, i.invoice_number, i.request_id, r.request_number, i.offer_id, i.customer_id, i.status,
                    i.issue_date, i.service_date, i.due_date, i.subtotal, i.discount_percent, i.discount_amount,
                    i.net_total, i.vat_rate, i.vat_amount, i.gross_total, i.notes, i.cancel_reason, i.pdf_path, i.paid_at, i.created_at,
                    i.cancels_invoice_id, o.invoice_number AS cancels_number, o.issue_date AS cancels_issue_date, o.paid_at AS cancels_paid_at,
                    s.id AS cancelled_by_id, s.invoice_number AS cancelled_by_number
             FROM invoices i JOIN requests r ON r.id = i.request_id
             LEFT JOIN invoices o ON o.id = i.cancels_invoice_id
             LEFT JOIN invoices s ON s.cancels_invoice_id = i.id
             WHERE i.id = ?'
        );
        $st->execute([$id]);
        $invoice = $st->fetch();
        if ($invoice === false) {
            return null;
        }
        $st = $this->db->prepare(
            'SELECT position, item_type, service_id, description, quantity, unit, unit_price, total
             FROM invoice_items WHERE invoice_id = ? ORDER BY position, id'
        );
        $st->execute([$id]);
        $invoice['items'] = array_map(static function (array $i): array {
            $i['quantity'] = (float) $i['quantity'];
            return $i;
        }, $st->fetchAll());
        return $invoice;
    }

    /** API view: no storage path, adds the PDF URL; customers also lose internal ids. */
    public static function toPublic(array $invoice, bool $forCustomer): array
    {
        unset($invoice['pdf_path'], $invoice['cancels_issue_date'], $invoice['cancels_paid_at']);
        if ($forCustomer) {
            unset($invoice['customer_id']);
        }
        $invoice['pdf_url'] = "/invoices/{$invoice['id']}/pdf";
        return $invoice;
    }

    /** @return list<array<string,mixed>> */
    public function listForCustomer(int $customerId): array
    {
        $st = $this->db->prepare(
            "SELECT i.id, i.invoice_number, i.request_id, r.request_number, i.status, i.issue_date, i.due_date, i.gross_total, i.paid_at,
                    i.cancels_invoice_id, o.invoice_number AS cancels_number, x.id AS cancelled_by_id, x.invoice_number AS cancelled_by_number
             FROM invoices i JOIN requests r ON r.id = i.request_id
             LEFT JOIN invoices o ON o.id = i.cancels_invoice_id
             LEFT JOIN invoices x ON x.cancels_invoice_id = i.id
             WHERE i.customer_id = ? AND i.status <> 'entwurf'
             ORDER BY i.issue_date DESC, i.id DESC"
        );
        $st->execute([$customerId]);
        return $st->fetchAll();
    }

    /** @return array{items:list<array<string,mixed>>,total:int} */
    public function listAll(?string $status, int $page, int $perPage): array
    {
        $where = $status === null ? '' : 'WHERE i.status = :status';
        $count = $this->db->prepare("SELECT COUNT(*) FROM invoices i {$where}");
        $st = $this->db->prepare(self::LIST_SELECT . " {$where} ORDER BY i.issue_date DESC, i.id DESC LIMIT :limit OFFSET :offset");
        if ($status !== null) {
            $count->bindValue('status', $status);
            $st->bindValue('status', $status);
        }
        $count->execute();
        $st->bindValue('limit', $perPage, PDO::PARAM_INT);
        $st->bindValue('offset', ($page - 1) * $perPage, PDO::PARAM_INT);
        $st->execute();
        return ['items' => $st->fetchAll(), 'total' => (int) $count->fetchColumn()];
    }

    /** offen/ueberfaellig → bezahlt. (Cancelling: cancel().) @throws HttpException 404 / 409 */
    public function setStatus(int $id, string $status): void
    {
        $this->db->beginTransaction();
        try {
            $st = $this->db->prepare('SELECT status FROM invoices WHERE id = ? FOR UPDATE');
            $st->execute([$id]);
            $current = $st->fetchColumn();
            if ($current === false) {
                throw new HttpException('Rechnung nicht gefunden.', 404);
            }
            if (!in_array($current, ['offen', 'ueberfaellig'], true)) {
                throw new HttpException(self::lockedText((string) $current), 409);
            }
            $this->db->prepare('UPDATE invoices SET status = ?, paid_at = ? WHERE id = ?')
                ->execute([$status, $status === 'bezahlt' ? date('Y-m-d H:i:s') : null, $id]);
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /** Is there already a valid (not cancelled) invoice for this offer? */
    public function existsForOffer(int $offerId): bool
    {
        $st = $this->db->prepare("SELECT COUNT(*) FROM invoices WHERE offer_id = ? AND status <> 'storniert'");
        $st->execute([$offerId]);
        return (int) $st->fetchColumn() > 0;
    }

    /** Absolute path for a stored PDF name; only names this class creates are accepted. */
    public static function pdfPath(string $relative): string
    {
        if (!preg_match('/^RE-\d{4}-\d{5}-[a-f0-9]{16}\.pdf$/', $relative)) {
            throw new RuntimeException('Invalid invoice path');
        }
        $dir = dirname(rtrim((string) Config::get('uploads.path'), '/\\')) . DIRECTORY_SEPARATOR . 'invoices';
        if (!is_dir($dir) && !mkdir($dir, 0750, true) && !is_dir($dir)) {
            throw new RuntimeException("Cannot create {$dir}");
        }
        if (!is_file($dir . DIRECTORY_SEPARATOR . '.htaccess')) {
            file_put_contents($dir . DIRECTORY_SEPARATOR . '.htaccess', "# BROVIAL invoices: served only through the API.\nRequire all denied\nOptions -Indexes\n");
        }
        return $dir . DIRECTORY_SEPARATOR . $relative;
    }
}
