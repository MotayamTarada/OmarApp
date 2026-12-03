<?php

declare(strict_types=1);

namespace Brovial\Validation;

use Brovial\Helpers\HttpException;
use Brovial\Helpers\Validator;
use PDO;

/**
 * Validates POST /api/requests against the questions stored in the database.
 *
 * Body:
 *   {
 *     "title": "optional",            "description": "optional, multi-line",
 *     "street": "...", "zip": "12345", "city": "...",
 *     "preferred_date": "YYYY-MM-DD (optional, not in the past)",
 *     "services": [
 *       { "service_id": 5, "note": "optional",
 *         "answers": [
 *           { "question_id": 25, "option_ids": [51] },   // single_choice / multi_choice
 *           { "question_id": 26, "value": 24.5 },        // number
 *           { "question_id": 27, "value": true },        // boolean
 *           { "question_id": 30, "value": "Text" },      // text / textarea
 *           { "question_id": 31, "value": "2026-12-01" } // date
 *         ] }
 *     ]
 *   }
 *
 * Error keys: "services", "services.<index>", "service.<service_id>",
 * "service.<service_id>.note", "service.<service_id>.answers",
 * "service.<service_id>.question.<question_id>", plus the top-level field names.
 */
final class RequestValidator
{
    public const MAX_SERVICES = 16;
    public const MAX_TEXT = 255;
    public const MAX_TEXTAREA = 5000;
    private const NUMBER_LIMIT = 999999999.99; // DECIMAL(12,2)

    public function __construct(private PDO $db)
    {
    }

    /**
     * @param array<string,mixed> $input
     * @return array{title:?string,description:?string,street:string,zip:string,city:string,preferred_date:?string,
     *               services:list<array{service_id:int,name:string,note:?string,answers:list<array<string,mixed>>}>}
     * @throws HttpException 422
     */
    public function validate(array $input): array
    {
        $v = (new Validator($input))
            ->string('title', false, 200)
            ->text('description', false, self::MAX_TEXTAREA)
            ->string('street', true, 150)
            ->string('zip', true, 5, 0, '/^\d{5}$/', 'Die Postleitzahl muss aus 5 Ziffern bestehen.')
            ->string('city', true, 100)
            ->date('preferred_date', false, true);

        $services = $this->validateServices($input['services'] ?? null, $v);

        $clean = $v->validate(); // throws 422 with every collected error
        $clean['services'] = $services;
        return $clean;
    }

    /** @return list<array{service_id:int,name:string,note:?string,answers:list<array<string,mixed>>}> */
    private function validateServices($raw, Validator $v): array
    {
        if (!is_array($raw) || $raw === [] || !self::isList($raw)) {
            $v->addError('services', 'Bitte wählen Sie mindestens eine Leistung aus.');
            return [];
        }
        if (count($raw) > self::MAX_SERVICES) {
            $v->addError('services', 'Zu viele Leistungen in einer Anfrage.');
            return [];
        }

        // Collect ids first so all services and questions load in two queries.
        $ids = [];
        foreach ($raw as $i => $entry) {
            $id = is_array($entry) ? ($entry['service_id'] ?? null) : null;
            if (!is_int($id) || $id < 1) {
                $v->addError("services.{$i}", 'Ungültige Leistung.');
                continue;
            }
            if (in_array($id, $ids, true)) {
                $v->addError("service.{$id}", 'Diese Leistung wurde mehrfach ausgewählt.');
                continue;
            }
            $ids[] = $id;
        }
        if ($ids === []) {
            return [];
        }

        $active = $this->activeServices($ids);
        $questions = $this->activeQuestions(array_keys($active));

        $result = [];
        foreach ($raw as $entry) {
            $id = is_array($entry) ? ($entry['service_id'] ?? null) : null;
            if (!is_int($id) || !in_array($id, $ids, true)) {
                continue;
            }
            if (!isset($active[$id])) {
                $v->addError("service.{$id}", 'Diese Leistung ist nicht verfügbar.');
                continue;
            }
            $ids = array_values(array_diff($ids, [$id])); // handle each id once

            $note = $entry['note'] ?? null;
            if ($note !== null && (!is_string($note) || mb_strlen(trim($note), 'UTF-8') > 500 || !mb_check_encoding($note, 'UTF-8'))) {
                $v->addError("service.{$id}.note", 'Höchstens 500 Zeichen.');
                $note = null;
            }
            $note = is_string($note) && trim($note) !== '' ? trim($note) : null;

            $result[] = [
                'service_id' => $id,
                'name'       => $active[$id],
                'note'       => $note,
                'answers'    => $this->validateAnswers($id, $entry['answers'] ?? [], $questions[$id] ?? [], $v),
            ];
        }
        return $result;
    }

    /**
     * @param array<int,array<string,mixed>> $questions active questions of the service, by id
     * @return list<array<string,mixed>> rows for request_answers
     */
    private function validateAnswers(int $serviceId, $raw, array $questions, Validator $v): array
    {
        $prefix = "service.{$serviceId}";
        if (!is_array($raw) || ($raw !== [] && !self::isList($raw))) {
            $v->addError("{$prefix}.answers", 'Ungültige Antworten.');
            return [];
        }

        $rows = [];
        $answered = [];
        foreach ($raw as $answer) {
            $qid = is_array($answer) ? ($answer['question_id'] ?? null) : null;
            if (!is_int($qid)) {
                $v->addError("{$prefix}.answers", 'Ungültige Antworten.');
                continue;
            }
            $key = "{$prefix}.question.{$qid}";
            if (!isset($questions[$qid])) {
                $v->addError($key, 'Diese Frage gehört nicht zu dieser Leistung.');
                continue;
            }
            if (isset($answered[$qid])) {
                $v->addError($key, 'Diese Frage wurde mehrfach beantwortet.');
                continue;
            }
            $answered[$qid] = true;

            $new = $this->checkAnswer($questions[$qid], $answer, $key, $v);
            if ($new === null) {
                unset($answered[$qid]); // empty answer: counts as unanswered
                continue;
            }
            array_push($rows, ...$new);
        }

        foreach ($questions as $qid => $q) {
            if ((int) $q['is_required'] === 1 && !isset($answered[$qid])) {
                $v->addError("{$prefix}.question.{$qid}", 'Bitte beantworten Sie diese Frage.');
            }
        }
        return $rows;
    }

    /**
     * @return list<array<string,mixed>>|null rows to insert, [] on error, null if the answer is empty
     */
    private function checkAnswer(array $q, array $answer, string $key, Validator $v): ?array
    {
        $qid = (int) $q['id'];
        $type = $q['field_type'];

        if ($type === 'single_choice' || $type === 'multi_choice') {
            $ids = $answer['option_ids'] ?? null;
            if ($ids === null || $ids === []) {
                return null;
            }
            if (!is_array($ids) || !self::isList($ids)) {
                $v->addError($key, 'Ungültige Auswahl.');
                return [];
            }
            if ($type === 'single_choice' && count($ids) > 1) {
                $v->addError($key, 'Bitte nur eine Option auswählen.');
                return [];
            }
            if (count($ids) !== count(array_unique($ids, SORT_REGULAR))) {
                $v->addError($key, 'Ungültige Auswahl.');
                return [];
            }
            $rows = [];
            foreach ($ids as $optionId) {
                if (!is_int($optionId) || !isset($q['options'][$optionId])) {
                    $v->addError($key, 'Ungültige Auswahl.');
                    return [];
                }
                $rows[] = ['question_id' => $qid, 'option_id' => $optionId];
            }
            return $rows;
        }

        $value = $answer['value'] ?? null;
        if ($value === null || $value === '') {
            return null;
        }

        switch ($type) {
            case 'number':
                if (!is_int($value) && !is_float($value)) {
                    $v->addError($key, 'Bitte eine Zahl eingeben.');
                    return [];
                }
                $number = round((float) $value, 2);
                $min = $q['min_value'] !== null ? (float) $q['min_value'] : -self::NUMBER_LIMIT;
                $max = $q['max_value'] !== null ? (float) $q['max_value'] : self::NUMBER_LIMIT;
                if ($number < $min) {
                    $v->addError($key, 'Der Wert muss mindestens ' . self::formatNumber($min) . ' betragen.');
                    return [];
                }
                if ($number > $max) {
                    $v->addError($key, 'Der Wert darf höchstens ' . self::formatNumber($max) . ' betragen.');
                    return [];
                }
                return [['question_id' => $qid, 'value_number' => $number, 'unit' => $q['unit']]];

            case 'text':
            case 'textarea':
                if (!is_string($value) || !mb_check_encoding($value, 'UTF-8')) {
                    $v->addError($key, 'Ungültiger Wert.');
                    return [];
                }
                $text = trim(str_replace("\r\n", "\n", $value));
                if ($text === '') {
                    return null;
                }
                $max = $type === 'text' ? self::MAX_TEXT : self::MAX_TEXTAREA;
                $forbidden = $type === 'text' ? '/[\x00-\x1F\x7F]/' : '/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/';
                if (preg_match($forbidden, $text)) {
                    $v->addError($key, 'Enthält ungültige Zeichen.');
                    return [];
                }
                if (mb_strlen($text, 'UTF-8') > $max) {
                    $v->addError($key, "Höchstens {$max} Zeichen.");
                    return [];
                }
                return [['question_id' => $qid, 'value_text' => $text]];

            case 'boolean':
                if (!is_bool($value)) {
                    $v->addError($key, 'Bitte Ja oder Nein wählen.');
                    return [];
                }
                return [['question_id' => $qid, 'value_bool' => $value ? 1 : 0]];

            case 'date':
                $date = is_string($value) ? Validator::parseDate($value) : null;
                if ($date === null) {
                    $v->addError($key, 'Bitte ein gültiges Datum angeben.');
                    return [];
                }
                return [['question_id' => $qid, 'value_date' => $date]];
        }

        $v->addError($key, 'Unbekannter Fragetyp.');
        return [];
    }

    /** @param int[] $ids @return array<int,string> id => name of the active ones */
    private function activeServices(array $ids): array
    {
        $in = implode(',', array_fill(0, count($ids), '?'));
        $st = $this->db->prepare("SELECT id, name FROM services WHERE is_active = 1 AND id IN ({$in})");
        $st->execute($ids);
        $result = [];
        foreach ($st->fetchAll() as $row) {
            $result[(int) $row['id']] = $row['name'];
        }
        return $result;
    }

    /**
     * Active questions with their active options, grouped by service. Choice
     * questions without active options are left out, exactly like
     * GET /services/{id}/questions does, so they are never required.
     * @param int[] $serviceIds
     * @return array<int,array<int,array<string,mixed>>>
     */
    private function activeQuestions(array $serviceIds): array
    {
        if ($serviceIds === []) {
            return [];
        }
        $in = implode(',', array_fill(0, count($serviceIds), '?'));

        $st = $this->db->prepare(
            "SELECT id, service_id, field_type, unit, min_value, max_value, is_required
             FROM questions WHERE is_active = 1 AND service_id IN ({$in})"
        );
        $st->execute($serviceIds);
        $questions = [];
        foreach ($st->fetchAll() as $q) {
            $q['options'] = [];
            $questions[(int) $q['id']] = $q;
        }

        $st = $this->db->prepare(
            "SELECT o.id, o.question_id FROM question_options o
             JOIN questions q ON q.id = o.question_id
             WHERE o.is_active = 1 AND q.is_active = 1 AND q.service_id IN ({$in})"
        );
        $st->execute($serviceIds);
        foreach ($st->fetchAll() as $o) {
            $questions[(int) $o['question_id']]['options'][(int) $o['id']] = true;
        }

        $byService = [];
        foreach ($questions as $id => $q) {
            $isChoice = in_array($q['field_type'], ['single_choice', 'multi_choice'], true);
            if ($isChoice && $q['options'] === []) {
                continue;
            }
            $byService[(int) $q['service_id']][$id] = $q;
        }
        return $byService;
    }

    private static function isList(array $array): bool
    {
        $i = 0;
        foreach ($array as $key => $_) {
            if ($key !== $i++) {
                return false;
            }
        }
        return true;
    }

    /** 1234.5 → "1.234,5" (German format, no trailing zeros). */
    private static function formatNumber(float $n): string
    {
        $s = number_format($n, 2, ',', '.');
        return rtrim(rtrim($s, '0'), ',');
    }
}
