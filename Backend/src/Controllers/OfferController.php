<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\Message;
use Brovial\Models\Offer;
use Brovial\Validation\OfferValidator;

/**
 * Offers.
 *   Admin:    POST /api/admin/requests/{id}/offer, GET|PUT /api/admin/offers/{id}, POST /api/admin/offers/{id}/send
 *   Customer: GET /api/offers, GET /api/offers/{id}, POST /api/offers/{id}/accept, POST /api/offers/{id}/decline
 */
final class OfferController
{
    // ---------------------------------------------------------------- admin

    /** POST /api/admin/requests/{id}/offer: new draft with line items. */
    public function create(array $params): void
    {
        $admin = Auth::requireRole(['admin']);
        $requestId = $params['id'];
        $serviceIds = self::requestServiceIds($requestId); // 404 if missing
        $data = OfferValidator::validate(Request::json(), $serviceIds);
        $offers = new Offer();
        $id = $offers->createDraft($requestId, (int) $admin['id'], $data);
        jsonResponse(true, 'Angebotsentwurf erstellt.', ['offer' => $offers->find($id)], 201);
    }

    /** PUT /api/admin/offers/{id}: replace items/discount/validity of a draft. */
    public function update(array $params): void
    {
        Auth::requireRole(['admin']);
        $offers = new Offer();
        $offer = self::adminOffer($offers, $params['id']);
        $data = OfferValidator::validate(Request::json(), self::requestServiceIds((int) $offer['request_id']));
        $offers->updateDraft($params['id'], $data);
        jsonResponse(true, 'Angebot gespeichert.', ['offer' => $offers->find($params['id'])]);
    }

    /** GET /api/admin/offers/{id} */
    public function adminShow(array $params): void
    {
        Auth::requireRole(['admin']);
        $offers = new Offer();
        $offers->expireOverdue();
        jsonResponse(true, 'OK', ['offer' => self::adminOffer($offers, $params['id'])]);
    }

    /** POST /api/admin/offers/{id}/send */
    public function send(array $params): void
    {
        Auth::requireRole(['admin']);
        $offers = new Offer();
        $offers->send($params['id']);
        jsonResponse(true, 'Angebot an den Kunden gesendet.', ['offer' => $offers->find($params['id'])]);
    }

    // ---------------------------------------------------------------- customer

    /** GET /api/offers */
    public function index(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $offers = new Offer();
        $offers->expireOverdue();
        jsonResponse(true, 'OK', ['offers' => $offers->listForCustomer((int) $user['id'])]);
    }

    /** GET /api/offers/{id} */
    public function show(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $offers = new Offer();
        $offers->expireOverdue();
        jsonResponse(true, 'OK', ['offer' => Offer::toCustomer(self::customerOffer($offers, $params['id'], (int) $user['id']))]);
    }

    /** POST /api/offers/{id}/accept */
    public function accept(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $offers = new Offer();
        $offers->respond($params['id'], (int) $user['id'], true);
        jsonResponse(true, 'Angebot angenommen. Vielen Dank!', ['offer' => Offer::toCustomer($offers->find($params['id']))]);
    }

    /** POST /api/offers/{id}/decline  { "reason": "optional, ≤ 1000" } */
    public function decline(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $data = (new Validator(Request::json()))->text('reason', false, 1000)->validate();
        $offers = new Offer();
        $offers->respond($params['id'], (int) $user['id'], false);
        $offer = $offers->find($params['id']);
        if ($data['reason'] !== null) {
            // The reason goes into the request chat, where BROVIAL can answer it.
            (new Message())->create((int) $offer['request_id'], (int) $user['id'], "Angebot {$offer['offer_number']} abgelehnt. Grund: {$data['reason']}", false);
        }
        jsonResponse(true, 'Angebot abgelehnt.', ['offer' => Offer::toCustomer($offer)]);
    }

    // ---------------------------------------------------------------- helpers

    /** @return int[] service ids of the request. @throws HttpException 404 */
    private static function requestServiceIds(int $requestId): array
    {
        $db = Database::connection();
        $st = $db->prepare('SELECT id FROM requests WHERE id = ?');
        $st->execute([$requestId]);
        if ($st->fetchColumn() === false) {
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        $st = $db->prepare('SELECT service_id FROM request_services WHERE request_id = ?');
        $st->execute([$requestId]);
        return array_map('intval', $st->fetchAll(\PDO::FETCH_COLUMN));
    }

    private static function adminOffer(Offer $offers, int $id): array
    {
        $offer = $offers->find($id);
        if ($offer === null) {
            throw new HttpException('Angebot nicht gefunden.', 404);
        }
        return $offer;
    }

    /** Own, non-draft offer, else the same 404 (ids reveal nothing). */
    private static function customerOffer(Offer $offers, int $id, int $customerId): array
    {
        $offer = $offers->find($id);
        if ($offer === null || (int) $offer['customer_id'] !== $customerId || $offer['status'] === 'entwurf') {
            throw new HttpException('Angebot nicht gefunden.', 404);
        }
        return $offer;
    }
}
