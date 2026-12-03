<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Request;
use Brovial\Middleware\Auth;
use Brovial\Models\ServiceRequest;
use Brovial\Validation\RequestValidator;

/** Customer requests. All endpoints: JWT required, role "customer" only. */
final class RequestController
{
    private const MAX_PER_PAGE = 50;

    /** POST /api/requests */
    public function create(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $data = (new RequestValidator(Database::connection()))->validate(Request::json());

        $requests = new ServiceRequest();
        $id = $requests->create((int) $user['id'], $data);

        jsonResponse(true, 'Anfrage erfolgreich gesendet.', [
            'request' => $requests->findForCustomer($id, (int) $user['id']),
        ], 201);
    }

    /** GET /api/requests?page=1&per_page=20 */
    public function index(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $page = self::positiveIntParam('page', 1, 100000);
        $perPage = self::positiveIntParam('per_page', 20, self::MAX_PER_PAGE);

        $result = (new ServiceRequest())->listForCustomer((int) $user['id'], $page, $perPage);
        jsonResponse(true, 'OK', [
            'requests' => $result['items'],
            'meta'     => [
                'page'        => $page,
                'per_page'    => $perPage,
                'total'       => $result['total'],
                'total_pages' => (int) ceil($result['total'] / $perPage),
            ],
        ]);
    }

    /** GET /api/requests/{id} */
    public function show(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $request = (new ServiceRequest())->findForCustomer($params['id'], (int) $user['id']);
        if ($request === null) {
            // Same answer for "missing" and "someone else's": ids reveal nothing.
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        jsonResponse(true, 'OK', ['request' => $request]);
    }

    private static function positiveIntParam(string $name, int $default, int $max): int
    {
        $raw = $_GET[$name] ?? null;
        if ($raw === null || $raw === '') {
            return $default;
        }
        if (!is_string($raw) || !ctype_digit($raw) || strlen($raw) > 9 || (int) $raw < 1 || (int) $raw > $max) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, [
                $name => "Bitte eine ganze Zahl zwischen 1 und {$max} angeben.",
            ]);
        }
        return (int) $raw;
    }
}
