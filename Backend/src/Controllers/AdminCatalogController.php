<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\HttpException;
use Brovial\Helpers\Money;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\CatalogAdmin;

/**
 * Catalog editor (admin only).
 *   GET  /api/admin/services                         all services with usage counts
 *   POST /api/admin/services                         create
 *   PUT  /api/admin/services/order                   { ids: [...] } new order of all services
 *   GET|PUT|DELETE /api/admin/services/{id}          detail with all questions and options / edit / delete (unused only)
 *   POST /api/admin/services/{id}/activate|deactivate
 *   POST /api/admin/services/{id}/questions          create question
 *   PUT  /api/admin/services/{id}/questions/order
 *   PUT|DELETE /api/admin/questions/{id}, POST /api/admin/questions/{id}/activate|deactivate
 *   POST /api/admin/questions/{id}/options, PUT /api/admin/questions/{id}/options/order
 *   PUT|DELETE /api/admin/options/{id}, POST /api/admin/options/{id}/activate|deactivate
 */
final class AdminCatalogController
{
    /** Icon names the app can show (Frontend/lib/features/catalog/widgets/service_icon.dart). */
    public const ICONS = [
        'electrical_services', 'grid_on', 'layers', 'texture', 'construction', 'view_quilt', 'bathtub', 'apartment',
        'hardware', 'foundation', 'door_front', 'door_front_door', 'window', 'cleaning_services', 'home_repair_service',
        'ac_unit', 'yard', 'grass', 'home_work', 'handyman', 'plumbing', 'roofing', 'carpenter', 'build', 'house',
    ];
    private const FIELD_TYPES = ['single_choice', 'multi_choice', 'number', 'text', 'textarea', 'boolean', 'date'];
    private const CATEGORIES = ['allgemein', 'menge', 'material'];
    private const UNITS = ['m2', 'm', 'stueck'];
    private const PAINTING = '/maler|streich/iu';
    private const PAINTING_MESSAGE = 'Malerarbeiten und Streichen bietet BROVIAL nicht an.';

    // ---------------------------------------------------------------- services

    public function services(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'OK', ['services' => (new CatalogAdmin())->services(), 'icons' => self::ICONS]);
    }

    public function service(array $params): void
    {
        Auth::requireRole(['admin']);
        $service = (new CatalogAdmin())->serviceDetail($params['id']) ?? throw new HttpException('Dienstleistung nicht gefunden.', 404);
        jsonResponse(true, 'OK', ['service' => $service]);
    }

    public function createService(array $params): void
    {
        Auth::requireRole(['admin']);
        $data = self::serviceInput(Request::json(), true);
        jsonResponse(true, 'Dienstleistung angelegt.', ['service' => (new CatalogAdmin())->createService($data)], 201);
    }

    public function updateService(array $params): void
    {
        Auth::requireRole(['admin']);
        $data = self::serviceInput(Request::json(), false);
        jsonResponse(true, 'Dienstleistung gespeichert.', ['service' => (new CatalogAdmin())->updateService($params['id'], $data)]);
    }

    public function activateService(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Dienstleistung aktiviert.', ['service' => (new CatalogAdmin())->setServiceActive($params['id'], true)]);
    }

    public function deactivateService(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Dienstleistung deaktiviert.', ['service' => (new CatalogAdmin())->setServiceActive($params['id'], false)]);
    }

    public function deleteService(array $params): void
    {
        Auth::requireRole(['admin']);
        (new CatalogAdmin())->deleteService($params['id']);
        jsonResponse(true, 'Dienstleistung gelöscht.', ['id' => $params['id']]);
    }

    public function reorderServices(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Reihenfolge gespeichert.', ['services' => (new CatalogAdmin())->reorderServices(self::ids(Request::json()))]);
    }

    // ---------------------------------------------------------------- questions

    public function createQuestion(array $params): void
    {
        Auth::requireRole(['admin']);
        $data = self::questionInput(Request::json(), true);
        jsonResponse(true, 'Frage angelegt.', ['question' => (new CatalogAdmin())->createQuestion($params['id'], $data)], 201);
    }

    public function updateQuestion(array $params): void
    {
        Auth::requireRole(['admin']);
        $data = self::questionInput(Request::json(), false);
        jsonResponse(true, 'Frage gespeichert.', ['question' => (new CatalogAdmin())->updateQuestion($params['id'], $data)]);
    }

    public function activateQuestion(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Frage aktiviert.', ['question' => (new CatalogAdmin())->setQuestionActive($params['id'], true)]);
    }

    public function deactivateQuestion(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Frage deaktiviert.', ['question' => (new CatalogAdmin())->setQuestionActive($params['id'], false)]);
    }

    public function deleteQuestion(array $params): void
    {
        Auth::requireRole(['admin']);
        (new CatalogAdmin())->deleteQuestion($params['id']);
        jsonResponse(true, 'Frage gelöscht.', ['id' => $params['id']]);
    }

    public function reorderQuestions(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Reihenfolge gespeichert.', ['service' => (new CatalogAdmin())->reorderQuestions($params['id'], self::ids(Request::json()))]);
    }

    // ---------------------------------------------------------------- options

    public function createOption(array $params): void
    {
        Auth::requireRole(['admin']);
        $input = Request::json();
        $v = (new Validator($input))
            ->string('label', true, 255)
            ->string('value', false, 120, 1, '/^[a-z0-9_]+$/', 'Nur Kleinbuchstaben, Ziffern und _.');
        $active = self::bool($input, 'is_active', true, $v);
        self::noPainting($input, ['label', 'value'], $v);
        $clean = $v->validate();
        $option = (new CatalogAdmin())->createOption($params['id'], $clean['label'], $clean['value'], $active);
        jsonResponse(true, 'Antwortoption angelegt.', ['option' => $option], 201);
    }

    public function updateOption(array $params): void
    {
        Auth::requireRole(['admin']);
        $input = Request::json();
        $v = (new Validator($input))->string('label', true, 255);
        self::noPainting($input, ['label'], $v);
        $clean = $v->validate();
        jsonResponse(true, 'Antwortoption gespeichert.', ['option' => (new CatalogAdmin())->updateOption($params['id'], $clean['label'])]);
    }

    public function activateOption(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Antwortoption aktiviert.', ['option' => (new CatalogAdmin())->setOptionActive($params['id'], true)]);
    }

    public function deactivateOption(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Antwortoption deaktiviert.', ['option' => (new CatalogAdmin())->setOptionActive($params['id'], false)]);
    }

    public function deleteOption(array $params): void
    {
        Auth::requireRole(['admin']);
        (new CatalogAdmin())->deleteOption($params['id']);
        jsonResponse(true, 'Antwortoption gelöscht.', ['id' => $params['id']]);
    }

    public function reorderOptions(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Reihenfolge gespeichert.', ['question' => (new CatalogAdmin())->reorderOptions($params['id'], self::ids(Request::json()))]);
    }

    // ---------------------------------------------------------------- input

    private static function serviceInput(array $input, bool $create): array
    {
        $v = (new Validator($input))
            ->string('name', true, 120, 2)
            ->string('slug', false, 120, 2, '/^[a-z0-9]+(?:-[a-z0-9]+)*$/', 'Nur Kleinbuchstaben, Ziffern und Bindestriche.')
            ->string('icon', true, 64)
            ->string('short_description', false, 255)
            ->text('description', false, 5000);
        $active = $create ? self::bool($input, 'is_active', true, $v) : true;
        if (is_string($input['icon'] ?? null) && !in_array($input['icon'], self::ICONS, true)) {
            $v->addError('icon', 'Unbekanntes Symbol.');
        }
        self::noPainting($input, ['name', 'slug', 'short_description', 'description'], $v);
        $clean = $v->validate();
        if ($clean['slug'] === null) {
            $clean['slug'] = $create ? CatalogAdmin::slugFromName($clean['name']) : null;
        }
        if ($clean['slug'] !== null && preg_match(self::PAINTING, $clean['slug'])) {
            throw new HttpException(self::PAINTING_MESSAGE, 422, ['name' => self::PAINTING_MESSAGE]);
        }
        $clean['is_active'] = $active;
        return $clean;
    }

    private static function questionInput(array $input, bool $create): array
    {
        $v = (new Validator($input))
            ->string('label', true, 255)
            ->string('help_text', false, 500)
            ->string('placeholder', false, 255);
        $type = $input['field_type'] ?? null;
        if (!in_array($type, self::FIELD_TYPES, true)) {
            $v->addError('field_type', 'Bitte einen gültigen Feldtyp wählen.');
        }
        $category = $input['category'] ?? 'allgemein';
        if (!in_array($category, self::CATEGORIES, true)) {
            $v->addError('category', 'Bitte eine gültige Kategorie wählen.');
        }
        $unit = $input['unit'] ?? null;
        if ($unit !== null && !in_array($unit, self::UNITS, true)) {
            $v->addError('unit', 'Bitte m2, m oder stueck wählen.');
        } elseif ($unit !== null && $type !== 'number') {
            $v->addError('unit', 'Eine Einheit gibt es nur bei Zahlenfeldern.');
        }
        $min = self::decimal($input, 'min_value', $v);
        $max = self::decimal($input, 'max_value', $v);
        if (($min !== null || $max !== null) && $type !== 'number') {
            $v->addError($min !== null ? 'min_value' : 'max_value', 'Minimum und Maximum gibt es nur bei Zahlenfeldern.');
        } elseif ($min !== null && $max !== null && $min > $max) {
            $v->addError('max_value', 'Das Maximum muss mindestens so groß sein wie das Minimum.');
        }
        $required = self::bool($input, 'is_required', false, $v);
        $active = $create ? self::bool($input, 'is_active', true, $v) : true;
        self::noPainting($input, ['label', 'help_text', 'placeholder'], $v);
        $clean = $v->validate();
        return $clean + [
            'field_type' => $type,
            'category' => $category,
            'unit' => $unit,
            'min_value' => $min === null ? null : Money::decimal($min),
            'max_value' => $max === null ? null : Money::decimal($max),
            'is_required' => $required,
            'is_active' => $active,
        ];
    }

    /** Number with up to 2 decimals between 0 and 9 999 999 999,99, in hundredths; null when absent. */
    private static function decimal(array $input, string $field, Validator $v): ?int
    {
        if (!array_key_exists($field, $input) || $input[$field] === null) {
            return null;
        }
        $value = Money::hundredths($input[$field]);
        if ($value === null || $value < 0 || $value > 999999999999) {
            $v->addError($field, 'Bitte eine Zahl ≥ 0 mit höchstens 2 Nachkommastellen angeben.');
            return null;
        }
        return $value;
    }

    private static function bool(array $input, string $field, bool $default, Validator $v): bool
    {
        if (!array_key_exists($field, $input)) {
            return $default;
        }
        if (!is_bool($input[$field])) {
            $v->addError($field, 'Bitte true oder false angeben.');
            return $default;
        }
        return $input[$field];
    }

    /** @param list<string> $fields */
    private static function noPainting(array $input, array $fields, Validator $v): void
    {
        foreach ($fields as $field) {
            if (is_string($input[$field] ?? null) && preg_match(self::PAINTING, $input[$field])) {
                $v->addError($field, self::PAINTING_MESSAGE);
            }
        }
    }

    /** @return list<int> */
    private static function ids(array $input): array
    {
        $ids = $input['ids'] ?? null;
        if (!is_array($ids) || $ids === [] || count($ids) > 500 || array_filter($ids, static fn($id) => !is_int($id)) !== []) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['ids' => 'Bitte eine Liste von IDs angeben.']);
        }
        if (count(array_unique($ids)) !== count($ids)) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['ids' => 'Jede ID darf nur einmal vorkommen.']);
        }
        return array_values($ids);
    }
}
