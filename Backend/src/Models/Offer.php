<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Money;
use PDO;
use Throwable;

/**
 * Offers and their line items.
 *
 * Workflow: entwurf → (send) gesendet → (customer) angenommen | abgelehnt;
 * gesendet → abgelaufen when valid_until has passed or a newer offer for the
 * same request was sent. Customers never see drafts.
 */
final class Offer
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /** Marks sent offers past their validity as expired (lazy, before reads). */
    public function expireOverdue(): void
    {
        $this->db->exec("UPDATE offers SET status = 'abgelaufen' WHERE status = 'gesendet' AND valid_until < CURDATE()");
    }

    /** @param array $data validated by OfferValidator */
    public function createDraft(int $requestId, int $adminId, array $data): int
    {
        $this->db->beginTransaction();
        try {
            $st = $this->db->prepare(
                'INSERT INTO offers (offer_number, request_id, created_by, status, valid_until, notes,
                    subtotal, discount_percent, discount_amount, net_total, vat_rate, vat_amount, gross_total)
                 VALUES (?, ?, ?, \'entwurf\', ?, ?, ?, ?, ?, ?, ?, ?, ?)'
            );
            $st->execute(array_merge(['TMP-' . bin2hex(random_bytes(8)), $requestId, $adminId], $this->totalsRow($data)));
            $id = (int) $this->db->lastInsertId();
            $this->db->prepare('UPDATE offers SET offer_number = ? WHERE id = ?')
                ->execute([sprintf('AN-%s-%06d', date('Y'), $id), $id]);
            $this->insertItems($id, $data['items']);
            $this->db->commit();
            return $id;
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /** Replaces items and totals of a draft. @throws HttpException 409 if no longer a draft */
    public function updateDraft(int $offerId, array $data): void
    {
        $this->db->beginTransaction();
        try {
            $offer = $this->lock($offerId);
            if ($offer['status'] !== 'entwurf') {
                throw new HttpException('Nur Entwürfe können bearbeitet werden.', 409);
            }
            $this->db->prepare(
                'UPDATE offers SET valid_until = ?, notes = ?, subtotal = ?, discount_percent = ?, discount_amount = ?,
                    net_total = ?, vat_rate = ?, vat_amount = ?, gross_total = ? WHERE id = ?'
            )->execute(array_merge($this->totalsRow($data), [$offerId]));
            $this->db->prepare('DELETE FROM offer_items WHERE offer_id = ?')->execute([$offerId]);
            $this->insertItems($offerId, $data['items']);
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /**
     * Sends a draft to the customer. Older sent offers of the request expire,
     * the request moves to "angebot_erstellt", the customer is notified.
     */
    public function send(int $offerId): void
    {
        $this->db->beginTransaction();
        try {
            $offer = $this->lock($offerId);
            if ($offer['status'] !== 'entwurf') {
                throw new HttpException('Dieses Angebot wurde bereits gesendet.', 409);
            }
            if ($offer['valid_until'] !== null && $offer['valid_until'] < date('Y-m-d')) {
                throw new HttpException('Das Gültigkeitsdatum liegt in der Vergangenheit. Bitte das Angebot anpassen.', 409);
            }
            $request = $this->lockRequest((int) $offer['request_id']);
            if (in_array($request['status'], ['storniert', 'abgeschlossen'], true)) {
                throw new HttpException('Für eine abgeschlossene oder stornierte Anfrage kann kein Angebot gesendet werden.', 409);
            }

            $this->db->prepare("UPDATE offers SET status = 'abgelaufen' WHERE request_id = ? AND status = 'gesendet' AND id <> ?")
                ->execute([$offer['request_id'], $offerId]);
            $this->db->prepare("UPDATE offers SET status = 'gesendet', sent_at = NOW() WHERE id = ?")->execute([$offerId]);
            if ($request['status'] === 'neu') {
                $this->db->prepare("UPDATE requests SET status = 'angebot_erstellt' WHERE id = ?")->execute([$request['id']]);
            }
            (new Notification($this->db))->notifyUser(
                (int) $request['customer_id'],
                'offer_sent',
                "Neues Angebot {$offer['offer_number']}",
                "Für Ihre Anfrage {$request['request_number']} liegt ein Angebot über " . Money::format(Money::fromDecimal($offer['gross_total'])) . ' vor.',
                "/angebote/{$offerId}"
            );
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /**
     * Customer answer. Only for their own sent, still valid offer.
     * @throws HttpException 404 / 409
     */
    public function respond(int $offerId, int $customerId, bool $accept): void
    {
        $this->db->beginTransaction();
        try {
            $offer = $this->lock($offerId);
            $request = $this->lockRequest((int) $offer['request_id']);
            if ((int) $request['customer_id'] !== $customerId || $offer['status'] === 'entwurf') {
                throw new HttpException('Angebot nicht gefunden.', 404);
            }
            if ($offer['status'] === 'gesendet' && $offer['valid_until'] !== null && $offer['valid_until'] < date('Y-m-d')) {
                $this->db->prepare("UPDATE offers SET status = 'abgelaufen' WHERE id = ?")->execute([$offerId]);
                $this->db->commit();
                throw new HttpException('Dieses Angebot ist abgelaufen. Bitte fordern Sie ein neues Angebot an.', 409);
            }
            if ($offer['status'] !== 'gesendet') {
                $messages = [
                    'angenommen' => 'Dieses Angebot wurde bereits angenommen.',
                    'abgelehnt'  => 'Dieses Angebot wurde bereits abgelehnt.',
                    'abgelaufen' => 'Dieses Angebot ist nicht mehr gültig.',
                ];
                throw new HttpException($messages[$offer['status']] ?? 'Dieses Angebot kann nicht mehr beantwortet werden.', 409);
            }

            $status = $accept ? 'angenommen' : 'abgelehnt';
            $this->db->prepare('UPDATE offers SET status = ?, responded_at = NOW() WHERE id = ?')->execute([$status, $offerId]);
            if ($accept && in_array($request['status'], ['neu', 'angebot_erstellt'], true)) {
                $this->db->prepare("UPDATE requests SET status = 'angenommen' WHERE id = ?")->execute([$request['id']]);
            }
            (new Notification($this->db))->notifyAdmins(
                $accept ? 'offer_accepted' : 'offer_declined',
                ($accept ? 'Angebot angenommen: ' : 'Angebot abgelehnt: ') . $offer['offer_number'],
                "Anfrage {$request['request_number']}",
                "/admin/angebote/{$offerId}"
            );
            $this->db->commit();
        } catch (HttpException $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    /** Full offer with items and request reference, or null. */
    public function find(int $offerId): ?array
    {
        $st = $this->db->prepare(
            'SELECT o.id, o.offer_number, o.request_id, r.request_number, r.title AS request_title, r.customer_id,
                    o.status, o.valid_until, o.notes, o.subtotal, o.discount_percent, o.discount_amount,
                    o.net_total, o.vat_rate, o.vat_amount, o.gross_total, o.sent_at, o.responded_at, o.created_at
             FROM offers o JOIN requests r ON r.id = o.request_id WHERE o.id = ?'
        );
        $st->execute([$offerId]);
        $offer = $st->fetch();
        if ($offer === false) {
            return null;
        }
        $st = $this->db->prepare(
            'SELECT id, position, item_type, service_id, description, quantity, unit, unit_price, total
             FROM offer_items WHERE offer_id = ? ORDER BY position, id'
        );
        $st->execute([$offerId]);
        $offer['items'] = array_map(static function (array $i): array {
            $i['quantity'] = (float) $i['quantity'];
            return $i;
        }, $st->fetchAll());
        return $offer;
    }

    /** Customer view of an offer (no drafts, no internal fields). */
    public static function toCustomer(array $offer): array
    {
        unset($offer['customer_id']);
        return $offer;
    }

    /** @return list<array<string,mixed>> the customer's offers, newest first, no drafts */
    public function listForCustomer(int $customerId): array
    {
        $st = $this->db->prepare(
            "SELECT o.id, o.offer_number, o.request_id, r.request_number, r.title AS request_title,
                    o.status, o.valid_until, o.gross_total, o.sent_at, o.responded_at
             FROM offers o JOIN requests r ON r.id = o.request_id
             WHERE r.customer_id = ? AND o.status <> 'entwurf'
             ORDER BY o.sent_at DESC, o.id DESC"
        );
        $st->execute([$customerId]);
        return $st->fetchAll();
    }

    /** @return list<array<string,mixed>> all offers of a request (admin) */
    public function listForRequest(int $requestId): array
    {
        $st = $this->db->prepare(
            'SELECT id, offer_number, status, valid_until, gross_total, sent_at, responded_at, created_at
             FROM offers WHERE request_id = ? ORDER BY id DESC'
        );
        $st->execute([$requestId]);
        return $st->fetchAll();
    }

    private function totalsRow(array $d): array
    {
        return [
            $d['valid_until'],
            $d['notes'],
            Money::decimal($d['subtotal']),
            Money::decimal($d['discount_percent']),
            Money::decimal($d['discount_amount']),
            Money::decimal($d['net_total']),
            Money::decimal($d['vat_rate']),
            Money::decimal($d['vat_amount']),
            Money::decimal($d['gross_total']),
        ];
    }

    private function insertItems(int $offerId, array $items): void
    {
        $st = $this->db->prepare(
            'INSERT INTO offer_items (offer_id, service_id, position, item_type, description, quantity, unit, unit_price, total)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)'
        );
        foreach ($items as $item) {
            $st->execute([
                $offerId,
                $item['service_id'],
                $item['position'],
                $item['item_type'],
                $item['description'],
                Money::decimal($item['quantity']),
                $item['unit'],
                Money::decimal($item['unit_price']),
                Money::decimal($item['total']),
            ]);
        }
    }

    /** @throws HttpException 404 */
    private function lock(int $offerId): array
    {
        $st = $this->db->prepare('SELECT * FROM offers WHERE id = ? FOR UPDATE');
        $st->execute([$offerId]);
        $offer = $st->fetch();
        if ($offer === false) {
            throw new HttpException('Angebot nicht gefunden.', 404);
        }
        return $offer;
    }

    private function lockRequest(int $requestId): array
    {
        $st = $this->db->prepare('SELECT id, customer_id, status, request_number FROM requests WHERE id = ? FOR UPDATE');
        $st->execute([$requestId]);
        return $st->fetch();
    }
}
