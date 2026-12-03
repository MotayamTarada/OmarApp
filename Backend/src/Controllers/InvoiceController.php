<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\Config;
use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Jwt;
use Brovial\Helpers\Money;
use Brovial\Helpers\Params;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\Invoice;
use Brovial\Models\Offer;
use Brovial\Models\User;
use Brovial\Validation\OfferValidator;
use InvalidArgumentException;

/**
 * Invoices.
 *   Admin:    POST /api/admin/invoices, GET /api/admin/invoices, GET /api/admin/invoices/{id},
 *             POST /api/admin/invoices/{id}/paid, POST /api/admin/invoices/{id}/cancel
 *   Customer: GET /api/invoices, GET /api/invoices/{id}
 *   Both:     GET /api/invoices/{id}/pdf (Bearer or ?token=), POST /api/invoices/{id}/pdf-link
 */
final class InvoiceController
{
    private const STATUSES = ['offen', 'bezahlt', 'ueberfaellig', 'storniert', 'storno'];
    private const DOWNLOAD_ISSUER = 'brovial-download';
    private const DOWNLOAD_TTL = 300;

    // ---------------------------------------------------------------- admin

    /**
     * POST /api/admin/invoices
     *   { request_id, offer_id }                           → items and discount from the accepted offer
     *   { request_id, items: [...], discount_percent }     → own items (same format as offers)
     *   plus optional issue_date (≤ today), service_date (≤ issue_date), due_date (≥ issue_date), notes
     */
    public function create(array $params): void
    {
        $admin = Auth::requireRole(['admin']);
        $input = Request::json();
        $v = (new Validator($input))
            ->date('issue_date', false)
            ->date('service_date', false)
            ->date('due_date', false)
            ->text('notes', false, 2000);
        $requestId = $input['request_id'] ?? null;
        $offerId = $input['offer_id'] ?? null;
        if (!is_int($requestId)) {
            $v->addError('request_id', 'Bitte eine Anfrage angeben.');
        }
        if ($offerId !== null && !is_int($offerId)) {
            $v->addError('offer_id', 'Ungültiges Angebot.');
        }
        if ($offerId !== null && array_key_exists('items', $input)) {
            $v->addError('items', 'Entweder ein Angebot oder eigene Positionen angeben, nicht beides.');
        }
        $clean = $v->validate();

        $issue = $clean['issue_date'] ?? date('Y-m-d');
        $service = $clean['service_date'] ?? $issue;
        $due = $clean['due_date'] ?? date('Y-m-d', strtotime($issue . ' +' . (int) Config::get('billing.payment_days') . ' days'));
        $dateErrors = [];
        if ($issue > date('Y-m-d')) {
            $dateErrors['issue_date'] = 'Das Rechnungsdatum darf nicht in der Zukunft liegen.';
        }
        if ($service > $issue) {
            $dateErrors['service_date'] = 'Das Leistungsdatum darf nicht nach dem Rechnungsdatum liegen.';
        }
        if ($due < $issue) {
            $dateErrors['due_date'] = 'Das Fälligkeitsdatum darf nicht vor dem Rechnungsdatum liegen.';
        }
        if ($dateErrors !== []) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, $dateErrors);
        }

        $db = Database::connection();
        $st = $db->prepare('SELECT id, customer_id, status, request_number, street, zip, city FROM requests WHERE id = ?');
        $st->execute([$requestId]);
        $request = $st->fetch();
        if ($request === false) {
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        if ($request['status'] === 'storniert') {
            throw new HttpException('Für eine stornierte Anfrage kann keine Rechnung erstellt werden.', 409);
        }

        $invoices = new Invoice();
        if ($offerId !== null) {
            $offer = (new Offer())->find($offerId);
            if ($offer === null || (int) $offer['request_id'] !== $requestId) {
                throw new HttpException('Angebot nicht gefunden.', 404);
            }
            if ($offer['status'] !== 'angenommen') {
                throw new HttpException('Rechnungen können nur aus angenommenen Angeboten erstellt werden.', 409);
            }
            if ($invoices->existsForOffer($offerId)) {
                throw new HttpException('Für dieses Angebot gibt es bereits eine Rechnung.', 409);
            }
            $data = [
                'items' => array_map(static fn(array $i) => [
                    'position' => $i['position'], 'item_type' => $i['item_type'], 'service_id' => $i['service_id'],
                    'description' => $i['description'], 'quantity' => Money::fromDecimal(number_format($i['quantity'], 2, '.', '')),
                    'unit' => $i['unit'], 'unit_price' => Money::fromDecimal($i['unit_price']), 'total' => Money::fromDecimal($i['total']),
                ], $offer['items']),
                'discount_percent' => Money::fromDecimal($offer['discount_percent']),
                'subtotal'         => Money::fromDecimal($offer['subtotal']),
                'discount_amount'  => Money::fromDecimal($offer['discount_amount']),
                'net_total'        => Money::fromDecimal($offer['net_total']),
                'vat_rate'         => Money::fromDecimal($offer['vat_rate']),
                'vat_amount'       => Money::fromDecimal($offer['vat_amount']),
                'gross_total'      => Money::fromDecimal($offer['gross_total']),
            ];
        } else {
            $st = $db->prepare('SELECT service_id FROM request_services WHERE request_id = ?');
            $st->execute([$requestId]);
            $data = OfferValidator::validate(['items' => $input['items'] ?? null, 'discount_percent' => $input['discount_percent'] ?? null], array_map('intval', $st->fetchAll(\PDO::FETCH_COLUMN)));
        }

        // array_merge: the invoice fields win over keys the offer validator also returns (notes, valid_until).
        $id = $invoices->create($request, (int) $admin['id'], array_merge($data, [
            'offer_id' => $offerId, 'issue_date' => $issue, 'service_date' => $service, 'due_date' => $due, 'notes' => $clean['notes'],
        ]));
        jsonResponse(true, 'Rechnung erstellt.', ['invoice' => Invoice::toPublic($invoices->find($id), false)], 201);
    }

    /** GET /api/admin/invoices?status=&page=&per_page= */
    public function adminIndex(array $params): void
    {
        Auth::requireRole(['admin']);
        $status = Params::oneOf('status', self::STATUSES);
        $page = Params::positiveInt('page', 1, 100000);
        $perPage = Params::positiveInt('per_page', 20, 50);
        $invoices = new Invoice();
        $invoices->markOverdue();
        $result = $invoices->listAll($status, $page, $perPage);
        jsonResponse(true, 'OK', [
            'invoices' => $result['items'],
            'meta'     => ['page' => $page, 'per_page' => $perPage, 'total' => $result['total'], 'total_pages' => (int) ceil($result['total'] / $perPage)],
        ]);
    }

    /** GET /api/admin/invoices/{id} */
    public function adminShow(array $params): void
    {
        Auth::requireRole(['admin']);
        $invoices = new Invoice();
        $invoices->markOverdue();
        jsonResponse(true, 'OK', ['invoice' => Invoice::toPublic(self::existing($invoices, $params['id']), false)]);
    }

    /** POST /api/admin/invoices/{id}/paid */
    public function markPaid(array $params): void
    {
        Auth::requireRole(['admin']);
        $invoices = new Invoice();
        $invoices->setStatus($params['id'], 'bezahlt');
        jsonResponse(true, 'Rechnung als bezahlt markiert.', ['invoice' => Invoice::toPublic($invoices->find($params['id']), false)]);
    }

    /**
     * POST /api/admin/invoices/{id}/cancel  { reason? }
     * Cancels an open, overdue or paid invoice and issues its Stornorechnung.
     */
    public function cancel(array $params): void
    {
        $admin = Auth::requireRole(['admin']);
        $clean = (new Validator(Request::json()))->text('reason', false, 500)->validate();
        $invoices = new Invoice();
        $stornoId = $invoices->cancel($params['id'], (int) $admin['id'], $clean['reason']);
        $storno = $invoices->find($stornoId);
        jsonResponse(true, "Rechnung storniert. Stornorechnung {$storno['invoice_number']} erstellt.", [
            'invoice' => Invoice::toPublic($invoices->find($params['id']), false),
            'storno'  => Invoice::toPublic($storno, false),
        ], 201);
    }

    // ---------------------------------------------------------------- customer

    /** GET /api/invoices */
    public function index(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $invoices = new Invoice();
        $invoices->markOverdue();
        jsonResponse(true, 'OK', ['invoices' => $invoices->listForCustomer((int) $user['id'])]);
    }

    /** GET /api/invoices/{id} */
    public function show(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $invoices = new Invoice();
        $invoices->markOverdue();
        jsonResponse(true, 'OK', ['invoice' => Invoice::toPublic(self::forViewer($invoices, $params['id'], $user), true)]);
    }

    /** POST /api/invoices/{id}/pdf-link: short-lived URL for browsers / external viewers. */
    public function pdfLink(array $params): void
    {
        $user = Auth::user();
        self::forViewer(new Invoice(), $params['id'], $user);
        $now = time();
        $token = Jwt::encode([
            'iss' => self::DOWNLOAD_ISSUER,
            'sub' => (string) $user['id'],
            'inv' => $params['id'],
            'iat' => $now,
            'exp' => $now + self::DOWNLOAD_TTL,
        ], (string) Config::get('jwt.secret'));
        jsonResponse(true, 'OK', [
            'url'        => "/invoices/{$params['id']}/pdf?token={$token}",
            'expires_in' => self::DOWNLOAD_TTL,
        ]);
    }

    /** GET /api/invoices/{id}/pdf: with Authorization header, or ?token= from pdf-link. */
    public function pdf(array $params): void
    {
        $token = $_GET['token'] ?? null;
        if (is_string($token) && $token !== '' && Request::bearerToken() === null) {
            try {
                $claims = Jwt::decode($token, (string) Config::get('jwt.secret'), self::DOWNLOAD_ISSUER);
            } catch (InvalidArgumentException $e) {
                throw new HttpException('Der Download-Link ist abgelaufen oder ungültig.', 401);
            }
            $user = ctype_digit((string) ($claims['sub'] ?? '')) ? (new User())->findById((int) $claims['sub']) : null;
            if ($user === null || (int) $user['is_active'] !== 1 || ($claims['inv'] ?? null) !== $params['id']) {
                throw new HttpException('Der Download-Link ist abgelaufen oder ungültig.', 401);
            }
        } else {
            $user = Auth::user();
        }

        $invoice = self::forViewer(new Invoice(), $params['id'], $user);
        $path = $invoice['pdf_path'] === null ? null : Invoice::pdfPath($invoice['pdf_path']);
        if ($path === null || !is_file($path)) {
            error_log("BROVIAL invoice {$invoice['id']} PDF missing");
            throw new HttpException('Das Rechnungsdokument ist nicht verfügbar.', 404);
        }
        while (ob_get_level() > 0) {
            ob_end_clean();
        }
        header('Content-Type: application/pdf');
        header('Content-Length: ' . filesize($path));
        $name = ($invoice['status'] === 'storno' ? 'Stornorechnung-' : 'Rechnung-') . $invoice['invoice_number'];
        header('Content-Disposition: attachment; filename="' . $name . '.pdf"');
        header('X-Content-Type-Options: nosniff');
        header('Cache-Control: private, no-store');
        readfile($path);
        exit;
    }

    // ---------------------------------------------------------------- helpers

    private static function existing(Invoice $invoices, int $id): array
    {
        $invoice = $invoices->find($id);
        if ($invoice === null) {
            throw new HttpException('Rechnung nicht gefunden.', 404);
        }
        return $invoice;
    }

    /** Admin: any invoice. Customer: own, not a draft (else 404). Others: 403. */
    private static function forViewer(Invoice $invoices, int $id, array $user): array
    {
        if ($user['role'] === 'admin') {
            return self::existing($invoices, $id);
        }
        if ($user['role'] !== 'customer') {
            throw new HttpException('Keine Berechtigung für diese Aktion.', 403);
        }
        $invoice = $invoices->find($id);
        if ($invoice === null || (int) $invoice['customer_id'] !== (int) $user['id'] || $invoice['status'] === 'entwurf') {
            throw new HttpException('Rechnung nicht gefunden.', 404);
        }
        return $invoice;
    }
}
