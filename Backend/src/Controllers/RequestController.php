<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\LoginAttempt;
use Brovial\Models\ServiceRequest;
use Brovial\Models\User;
use Brovial\Validation\RequestValidator;
use PDOException;

/**
 * Customer requests. JWT with role "customer" required, except
 * POST /api/requests/guest (request without an account).
 */
final class RequestController
{
    private const MAX_PER_PAGE = 50;

    /** Guest requests (no account): at most 5 per IP and 100 in total per hour. */
    private const GUEST_LIMIT_KEY = '#guest-request'; // not an email: never clashes with login limits
    private const GUEST_MAX_PER_IP = 5;
    private const GUEST_MAX_TOTAL = 100;
    private const GUEST_WINDOW_SECONDS = 3600;

    /** The guest's token only needs to live long enough to upload the photos/videos. */
    private const GUEST_TOKEN_TTL = 7200;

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

    /**
     * POST /api/requests/guest: request without an account (no login).
     *
     * Body: the same fields as POST /api/requests plus the contact details
     * first_name, last_name, email, phone. The sender becomes a guest customer
     * (or the existing guest with that email is reused). The answer contains
     * the request, a short-lived token for uploading its photos/videos, and a
     * claim token: registering with it on this device turns the guest into a
     * normal account that keeps the request.
     */
    public function createGuest(array $params): void
    {
        $ip = Request::clientIp();
        $attempts = new LoginAttempt();
        $lockedFor = $attempts->lockedForSeconds(
            self::GUEST_LIMIT_KEY,
            $ip,
            self::GUEST_MAX_PER_IP,
            self::GUEST_MAX_TOTAL,
            self::GUEST_WINDOW_SECONDS
        );
        if ($lockedFor > 0) {
            $minutes = (int) ceil($lockedFor / 60);
            throw new HttpException(
                "Zu viele Anfragen in kurzer Zeit. Bitte versuchen Sie es in {$minutes} Minute(n) erneut oder rufen Sie uns an.",
                429,
                [],
                ['Retry-After' => (string) $lockedFor]
            );
        }

        $input = Request::json();
        // Contact and request are checked together, so the form shows every error at once.
        $errors = [];
        $contact = [];
        try {
            $contact = (new Validator($input))
                ->string('first_name', true, 100)
                ->string('last_name', true, 100)
                ->email('email')
                ->string('phone', true, 40, 0, '/^\+?[0-9 ()\/-]{5,}$/', 'Bitte eine gültige Telefonnummer eingeben.')
                ->validate();
        } catch (HttpException $e) {
            $errors = $e->errors();
        }
        $data = [];
        try {
            $data = (new RequestValidator(Database::connection()))->validate($input);
        } catch (HttpException $e) {
            $errors += $e->errors();
        }
        if ($errors !== []) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, $errors);
        }

        $users = new User();
        $claimToken = bin2hex(random_bytes(32));
        $claimHash = hash('sha256', $claimToken);

        $existing = $users->findByEmail($contact['email']);
        if ($existing !== null && (int) $existing['is_guest'] !== 1) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 409, [
                'email' => 'Diese E-Mail-Adresse ist bereits registriert. Bitte melden Sie sich an, um die Anfrage zu senden.',
            ]);
        }
        if ($existing !== null && (int) $existing['is_active'] !== 1) {
            throw new HttpException('Für diese E-Mail-Adresse können keine Anfragen gesendet werden. Bitte wenden Sie sich an BROVIAL.', 403);
        }

        if ($existing !== null) {
            $guestId = (int) $existing['id'];
            $users->setGuestClaim($guestId, $claimHash);
        } else {
            try {
                $guestId = $users->createGuest($contact, $data['street'], $data['zip'], $data['city'], $claimHash);
            } catch (PDOException $e) {
                if ((string) $e->getCode() === '23000') {
                    // Same email registered in between: ask to log in (rare race).
                    throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 409, [
                        'email' => 'Diese E-Mail-Adresse ist bereits registriert. Bitte melden Sie sich an, um die Anfrage zu senden.',
                    ]);
                }
                throw $e;
            }
        }

        $requests = new ServiceRequest();
        $id = $requests->create($guestId, $data);
        $attempts->recordFailure(self::GUEST_LIMIT_KEY, $ip); // counts toward the per-IP limit

        $guest = $users->findById($guestId);
        jsonResponse(true, 'Anfrage erfolgreich gesendet.', [
            'request'     => $requests->findForCustomer($id, $guestId),
            'claim_token' => $claimToken,
        ] + Auth::issueToken($guest, self::GUEST_TOKEN_TTL), 201);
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
