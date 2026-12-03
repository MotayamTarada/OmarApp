<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\HttpException;
use Brovial\Helpers\Money;
use Brovial\Helpers\Params;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\Employee;

/**
 * Employee management (admin only).
 *   GET    /api/admin/employees?status=active|inactive|all   (default active)
 *   GET    /api/admin/employees/{id}
 *   POST   /api/admin/employees
 *   PUT    /api/admin/employees/{id}
 *   POST   /api/admin/employees/{id}/activate | /deactivate
 *   DELETE /api/admin/employees/{id}   (only without appointments and login)
 */
final class EmployeeController
{
    private const DEFAULT_COLOR = '#FFC400';

    public function index(array $params): void
    {
        Auth::requireRole(['admin']);
        $status = Params::oneOf('status', ['active', 'inactive', 'all']) ?? 'active';
        jsonResponse(true, 'OK', ['employees' => (new Employee())->list($status)]);
    }

    public function show(array $params): void
    {
        Auth::requireRole(['admin']);
        $employee = (new Employee())->detail($params['id']);
        if ($employee === null) {
            throw new HttpException('Mitarbeiter nicht gefunden.', 404);
        }
        jsonResponse(true, 'OK', ['employee' => $employee]);
    }

    public function create(array $params): void
    {
        Auth::requireRole(['admin']);
        $employee = (new Employee())->create(self::validate(Request::json()));
        jsonResponse(true, 'Mitarbeiter angelegt.', ['employee' => $employee], 201);
    }

    public function update(array $params): void
    {
        Auth::requireRole(['admin']);
        $employee = (new Employee())->update($params['id'], self::validate(Request::json()));
        jsonResponse(true, 'Mitarbeiter gespeichert.', ['employee' => $employee]);
    }

    public function activate(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Mitarbeiter aktiviert.', ['employee' => (new Employee())->setActive($params['id'], true)]);
    }

    public function deactivate(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Mitarbeiter deaktiviert.', ['employee' => (new Employee())->setActive($params['id'], false)]);
    }

    public function delete(array $params): void
    {
        Auth::requireRole(['admin']);
        (new Employee())->delete($params['id']);
        jsonResponse(true, 'Mitarbeiter gelöscht.', ['id' => $params['id']]);
    }

    /** @return array<string,mixed> */
    private static function validate(array $input): array
    {
        $v = (new Validator($input))
            ->string('first_name', true, 100)
            ->string('last_name', true, 100)
            ->string('phone', false, 40, 0, '/^\+?[0-9 ()\/-]{3,40}$/', 'Bitte nur Ziffern, Leerzeichen und + ( ) / - verwenden.')
            ->string('position', false, 100)
            ->string('calendar_color', false, 7, 0, '/^#[0-9A-Fa-f]{6}$/', 'Bitte eine Farbe im Format #RRGGBB angeben.');

        $email = $input['email'] ?? null;
        if ($email !== null && $email !== '') {
            $v->email('email');
        }

        $rate = null;
        if (array_key_exists('hourly_rate', $input) && $input['hourly_rate'] !== null) {
            $rate = Money::hundredths($input['hourly_rate']);
            if ($rate === null || $rate < 0 || $rate > 999999) {
                $v->addError('hourly_rate', 'Bitte einen Stundensatz zwischen 0 und 9.999,99 € angeben.');
            }
        }
        $clean = $v->validate();
        $clean['email'] = ($email === null || $email === '') ? null : $clean['email'];
        $clean['hourly_rate'] = $rate;
        $clean['calendar_color'] = strtoupper($clean['calendar_color'] ?? self::DEFAULT_COLOR);
        return $clean;
    }
}
