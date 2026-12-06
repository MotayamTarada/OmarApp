<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Params;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\Appointment;
use Brovial\Models\LoginAttempt;
use Brovial\Models\Service;
use Brovial\Models\ServiceRequest;

/**
 * Appointments.
 *   Customer: GET /api/appointments, POST /api/appointments, POST /api/appointments/{id}/cancel
 *   Admin:    GET /api/admin/appointments?from=&to=, POST /api/admin/appointments,
 *             GET|PUT /api/admin/appointments/{id}
 */
final class AppointmentController
{
    /** Customer slots: Mon–Sat, 07:00–19:00, quarter hours, 1–10 h, from tomorrow on. */
    private const OPEN_FROM = 7;
    private const OPEN_UNTIL = 19;
    private const BOOKABLE_REQUEST_STATUSES = ['angenommen', 'geplant', 'in_arbeit'];

    // ---------------------------------------------------------------- customer

    /** GET /api/appointments */
    public function index(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        jsonResponse(true, 'OK', ['appointments' => (new Appointment())->listForCustomer((int) $user['id'])]);
    }

    /** POST /api/appointments  { request_id, starts_at, ends_at, notes } */
    public function create(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $input = Request::json();
        $v = (new Validator($input))->text('notes', false, 1000);
        $requestId = $input['request_id'] ?? null;
        $inspection = ($input['inspection'] ?? false) === true;
        if ($inspection && !array_key_exists('request_id', $input)) {
            $v->string('street', true, 190)
                ->string('zip', true, 5, 5, '/^\d{5}$/D', 'Bitte eine fünfstellige Postleitzahl eingeben.')
                ->string('city', true, 100);
            [$start, $end] = self::times($input, $v);
            $clean = $v->validate();
            self::assertCustomerSlot($start, $end);
            $appointment = (new Appointment())->requestStandaloneInspection((int) $user['id'], $start, $end, $clean);
            jsonResponse(true, 'Terminwunsch gesendet. Wir bestätigen ihn so schnell wie möglich.', ['appointment' => $appointment], 201);
            return;
        }
        if (!is_int($requestId)) {
            $v->addError('request_id', 'Bitte eine Anfrage angeben.');
        }
        [$start, $end] = self::times($input, $v);
        $clean = $v->validate();

        $request = (new ServiceRequest())->ownerAndStatus($requestId);
        if ($request === null || (int) $request['customer_id'] !== (int) $user['id']) {
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        if ($inspection && !in_array($request['status'], ['neu', 'angebot_erstellt'], true)) {
            throw new HttpException('Eine Besichtigung ist vor Annahme eines Angebots möglich.', 409);
        }
        if (!$inspection && !in_array($request['status'], self::BOOKABLE_REQUEST_STATUSES, true)) {
            throw new HttpException('Ein Termin kann erst nach Annahme eines Angebots angefragt werden.', 409);
        }
        self::assertCustomerSlot($start, $end);

        $appointment = (new Appointment())->request($request, (int) $user['id'], $start, $end, $clean['notes'], $inspection);
        jsonResponse(true, 'Terminwunsch gesendet. Wir bestätigen ihn so schnell wie möglich.', ['appointment' => $appointment], 201);
    }

    /** Public guest inspection. Creates an appointment only. */
    public function createGuestInspection(array $params): void
    {
        $ip = Request::clientIp();
        $attempts = new LoginAttempt();
        $limitKey = '#guest-inspection';
        $retry = $attempts->lockedForSeconds($limitKey, $ip, 5, 100, 3600);
        if ($retry > 0) {
            throw new HttpException('Zu viele Terminanfragen. Bitte versuche es später erneut.', 429, [], ['Retry-After' => (string) $retry]);
        }
        $input = Request::json();
        $v = (new Validator($input))
            ->string('name', true, 190)
            ->email('email')
            ->string('phone', true, 40, 0, '/^\+?[0-9 ()\/-]{5,}$/D', 'Bitte eine gültige Telefonnummer eingeben.')
            ->string('street', true, 190)
            ->string('zip', true, 5, 5, '/^\d{5}$/D', 'Bitte eine fünfstellige Postleitzahl eingeben.')
            ->string('city', true, 100)
            ->text('notes', false, 1000);
        $serviceId = $input['service_id'] ?? null;
        $service = is_int($serviceId) ? (new Service())->findActive($serviceId) : null;
        if ($service === null || $service['slug'] === 'gartenarbeiten') {
            $v->addError('service_id', 'Bitte eine verfügbare Leistung auswählen.');
        }
        [$start, $end] = self::times($input, $v);
        $clean = $v->validate();
        self::assertCustomerSlot($start, $end);
        $attempts->recordFailure($limitKey, $ip);
        (new Appointment())->requestGuestInspection($service['name'], $start, $end, $clean);
        jsonResponse(true, 'Terminwunsch gesendet. Wir melden uns zur Bestätigung.', [], 201);
    }

    /** POST /api/appointments/{id}/cancel */
    public function cancel(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $appointment = (new Appointment())->cancelByCustomer($params['id'], (int) $user['id']);
        jsonResponse(true, 'Termin abgesagt.', ['appointment' => $appointment]);
    }

    // ---------------------------------------------------------------- admin

    /**
     * GET /api/admin/appointments?from=YYYY-MM-DD&to=YYYY-MM-DD&employee_id=&cancelled=0
     * Default: this week, all employees, cancelled ones included.
     */
    public function adminIndex(array $params): void
    {
        Auth::requireRole(['admin']);
        $from = Params::date('from') ?? date('Y-m-d', strtotime('monday this week'));
        $to = Params::date('to') ?? date('Y-m-d', strtotime($from . ' +6 days'));
        if ($to < $from || (strtotime($to) - strtotime($from)) > 92 * 86400) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['to' => 'Zeitraum ungültig (höchstens 3 Monate).']);
        }
        $employeeId = isset($_GET['employee_id']) ? Params::positiveInt('employee_id', 0, 999999999) : null;
        $withCancelled = (Params::oneOf('cancelled', ['0', '1']) ?? '1') === '1';
        jsonResponse(true, 'OK', [
            'from' => $from,
            'to' => $to,
            'appointments' => (new Appointment())->listBetween($from, $to, $employeeId, $withCancelled),
        ]);
    }

    /** GET /api/admin/appointments/{id} */
    public function adminShow(array $params): void
    {
        Auth::requireRole(['admin']);
        $appointment = (new Appointment())->findForAdmin($params['id']);
        if ($appointment === null) {
            throw new HttpException('Termin nicht gefunden.', 404);
        }
        jsonResponse(true, 'OK', ['appointment' => $appointment]);
    }

    /** POST /api/admin/appointments  { request_id, starts_at, ends_at, employee_id?, status?, title?, notes? } */
    public function adminCreate(array $params): void
    {
        $admin = Auth::requireRole(['admin']);
        $input = Request::json();
        $v = (new Validator($input))->text('notes', false, 1000)->string('title', false, 200);
        if (!is_int($input['request_id'] ?? null)) {
            $v->addError('request_id', 'Bitte eine Anfrage angeben.');
        }
        [$start, $end] = self::times($input, $v, 12);
        $status = $input['status'] ?? 'bestaetigt';
        if (!in_array($status, ['angefragt', 'bestaetigt'], true)) {
            $v->addError('status', 'Neue Termine sind „angefragt“ oder „bestaetigt“.');
        }
        $employeeId = self::employeeId($input, $v);
        $clean = $v->validate();

        $request = (new ServiceRequest())->ownerAndStatus($input['request_id']);
        if ($request === null) {
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        if (in_array($request['status'], ['storniert', 'abgeschlossen'], true)) {
            throw new HttpException('Für stornierte oder abgeschlossene Anfragen können keine Termine angelegt werden.', 409);
        }
        $appointment = (new Appointment())->createByAdmin($request, (int) $admin['id'], [
            'starts_at' => $start, 'ends_at' => $end, 'employee_id' => $employeeId, 'status' => $status,
            'title' => $clean['title'], 'notes' => $clean['notes'],
        ]);
        jsonResponse(true, 'Termin angelegt.', ['appointment' => $appointment], 201);
    }

    /** PUT /api/admin/appointments/{id}  any of { starts_at+ends_at, employee_id, status, notes } */
    public function adminUpdate(array $params): void
    {
        Auth::requireRole(['admin']);
        $input = Request::json();
        $v = (new Validator($input))->text('notes', false, 1000);
        $changes = [];
        if (array_key_exists('starts_at', $input) || array_key_exists('ends_at', $input)) {
            [$changes['starts_at'], $changes['ends_at']] = self::times($input, $v, 12);
        }
        if (array_key_exists('employee_id', $input)) {
            $changes['employee_id'] = self::employeeId($input, $v);
        }
        if (array_key_exists('status', $input)) {
            if (!in_array($input['status'], ['angefragt', 'bestaetigt', 'abgesagt', 'erledigt'], true)) {
                $v->addError('status', 'Ungültiger Status.');
            }
            $changes['status'] = $input['status'];
        }
        $clean = $v->validate();
        if (array_key_exists('notes', $input)) {
            $changes['notes'] = $clean['notes'];
        }
        if ($changes === []) {
            throw new HttpException('Bitte mindestens ein Feld ändern.', 422, ['status' => 'Keine Änderung angegeben.']);
        }
        jsonResponse(true, 'Termin gespeichert.', ['appointment' => (new Appointment())->updateByAdmin($params['id'], $changes)]);
    }

    // ---------------------------------------------------------------- helpers

    /**
     * starts_at / ends_at as "YYYY-MM-DDTHH:MM" (or with a space) → DB format.
     * @return array{0:string,1:string}
     */
    private static function times(array $input, Validator $v, int $maxHours = 10): array
    {
        $start = self::parseDateTime($input['starts_at'] ?? null);
        $end = self::parseDateTime($input['ends_at'] ?? null);
        if ($start === null) {
            $v->addError('starts_at', 'Bitte Beginn als JJJJ-MM-TTTHH:MM angeben.');
        }
        if ($end === null) {
            $v->addError('ends_at', 'Bitte Ende als JJJJ-MM-TTTHH:MM angeben.');
        }
        if ($start !== null && $end !== null) {
            $minutes = (strtotime($end) - strtotime($start)) / 60;
            if ($minutes <= 0) {
                $v->addError('ends_at', 'Das Ende muss nach dem Beginn liegen.');
            } elseif ($minutes > $maxHours * 60) {
                $v->addError('ends_at', "Ein Termin dauert höchstens {$maxHours} Stunden.");
            }
        }
        return [$start ?? '', $end ?? ''];
    }

    private static function parseDateTime($value): ?string
    {
        if (!is_string($value) || !preg_match('/^(\d{4}-\d{2}-\d{2})[T ](\d{2}):(\d{2})(?::00)?$/', $value, $m)) {
            return null;
        }
        if (Validator::parseDate($m[1]) === null || (int) $m[2] > 23 || (int) $m[3] > 59) {
            return null;
        }
        return "{$m[1]} {$m[2]}:{$m[3]}:00";
    }

    /** @throws HttpException 422 for slots customers may not request */
    private static function assertCustomerSlot(string $start, string $end): void
    {
        $s = strtotime($start);
        $e = strtotime($end);
        $errors = [];
        if ($s < strtotime('tomorrow')) {
            $errors['starts_at'] = 'Termine sind frühestens ab morgen möglich.';
        } elseif ($s > strtotime('+1 year')) {
            $errors['starts_at'] = 'Termine sind höchstens ein Jahr im Voraus möglich.';
        } elseif ((int) date('w', $s) === 0) {
            $errors['starts_at'] = 'Sonntags sind keine Termine möglich.';
        } elseif ((int) date('G', $s) < self::OPEN_FROM || (int) date('i', $s) % 15 !== 0) {
            $errors['starts_at'] = 'Termine beginnen frühestens um 07:00 Uhr, im 15-Minuten-Takt.';
        }
        $endMinutes = (int) date('G', $e) * 60 + (int) date('i', $e);
        if (date('Y-m-d', $s) !== date('Y-m-d', $e) || $endMinutes > self::OPEN_UNTIL * 60 || (int) date('i', $e) % 15 !== 0) {
            $errors['ends_at'] = 'Termine enden am selben Tag spätestens um 19:00 Uhr, im 15-Minuten-Takt.';
        } elseif ($e - $s < 3600) {
            $errors['ends_at'] = 'Ein Termin dauert mindestens 1 Stunde.';
        }
        if ($errors !== []) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, $errors);
        }
    }

    private static function employeeId(array $input, Validator $v): ?int
    {
        $id = $input['employee_id'] ?? null;
        if ($id === null) {
            return null;
        }
        if (!is_int($id)) {
            $v->addError('employee_id', 'Ungültiger Mitarbeiter.');
            return null;
        }
        $st = Database::connection()->prepare('SELECT id FROM employees WHERE id = ? AND is_active = 1');
        $st->execute([$id]);
        if ($st->fetchColumn() === false) {
            $v->addError('employee_id', 'Mitarbeiter nicht gefunden.');
            return null;
        }
        return $id;
    }
}
