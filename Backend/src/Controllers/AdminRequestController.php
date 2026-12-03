<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\HttpException;
use Brovial\Helpers\Params;
use Brovial\Helpers\Request;
use Brovial\Middleware\Auth;
use Brovial\Models\AdminStats;
use Brovial\Models\Offer;
use Brovial\Models\ServiceRequest;

/** Admin: all customer requests (needed to build offers). Role admin only. */
final class AdminRequestController
{
    private const STATUSES = ['neu', 'angebot_erstellt', 'angenommen', 'geplant', 'in_arbeit', 'abgeschlossen', 'storniert'];

    /** GET /api/admin/requests?status=neu&page=1&per_page=20 */
    public function index(array $params): void
    {
        Auth::requireRole(['admin']);
        $status = Params::oneOf('status', self::STATUSES);
        $page = Params::positiveInt('page', 1, 100000);
        $perPage = Params::positiveInt('per_page', 20, 50);
        (new Offer())->expireOverdue();
        $result = (new ServiceRequest())->listAll($status, $page, $perPage);
        jsonResponse(true, 'OK', [
            'requests' => $result['items'],
            'meta'     => ['page' => $page, 'per_page' => $perPage, 'total' => $result['total'], 'total_pages' => (int) ceil($result['total'] / $perPage)],
        ]);
    }

    /** GET /api/admin/dashboard */
    public function dashboard(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'OK', ['dashboard' => (new AdminStats())->dashboard()]);
    }

    /** PUT /api/admin/requests/{id}/status  { "status": "in_arbeit" } */
    public function setStatus(array $params): void
    {
        Auth::requireRole(['admin']);
        $status = Request::json()['status'] ?? null;
        if (!is_string($status) || !in_array($status, self::STATUSES, true)) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['status' => 'Ungültiger Status.']);
        }
        $requests = new ServiceRequest();
        $requests->setStatusByAdmin($params['id'], $status);
        jsonResponse(true, 'Status geändert.', ['request' => $requests->findForAdmin($params['id'])]);
    }

    /** GET /api/admin/customers?search=&page=&per_page= */
    public function customers(array $params): void
    {
        Auth::requireRole(['admin']);
        $search = $_GET['search'] ?? null;
        if ($search !== null && (!is_string($search) || mb_strlen($search) > 100)) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['search' => 'Höchstens 100 Zeichen.']);
        }
        $search = is_string($search) && trim($search) !== '' ? trim($search) : null;
        $page = Params::positiveInt('page', 1, 100000);
        $perPage = Params::positiveInt('per_page', 20, 50);
        $result = (new AdminStats())->customers($search, $page, $perPage);
        jsonResponse(true, 'OK', [
            'customers' => $result['items'],
            'meta'      => ['page' => $page, 'per_page' => $perPage, 'total' => $result['total'], 'total_pages' => (int) ceil($result['total'] / $perPage)],
        ]);
    }

    /** GET /api/admin/customers/{id} */
    public function customer(array $params): void
    {
        Auth::requireRole(['admin']);
        $customer = (new AdminStats())->customer($params['id']);
        if ($customer === null) {
            throw new HttpException('Kunde nicht gefunden.', 404);
        }
        jsonResponse(true, 'OK', ['customer' => $customer]);
    }

    /** GET /api/admin/requests/{id} */
    public function show(array $params): void
    {
        Auth::requireRole(['admin']);
        (new Offer())->expireOverdue();
        $request = (new ServiceRequest())->findForAdmin($params['id']);
        if ($request === null) {
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        jsonResponse(true, 'OK', ['request' => $request]);
    }
}
