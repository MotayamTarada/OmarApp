<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use PDO;
use PDOException;
use Throwable;

/**
 * Admin editing of the catalog: services, their questions and the answer
 * options. Everything already used by a request (a service in a request, a
 * question with answers, a chosen option) can only be deactivated, never
 * deleted; the foreign keys (ON DELETE RESTRICT) enforce the same.
 *
 * Malerarbeiten / Streichen: the database CHECK constraints refuse them; a
 * violation that slips past the input validation still ends as a 422.
 */
final class CatalogAdmin
{
    public const CHOICE_TYPES = ['single_choice', 'multi_choice'];

    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    // ---------------------------------------------------------------- services

    /** All services (active and inactive) with usage counts, in catalog order. */
    public function services(): array
    {
        $rows = $this->db->query(
            'SELECT s.id, s.name, s.slug, s.icon, s.short_description, s.description, s.sort_order, s.is_active, s.created_at, s.updated_at,
                    (SELECT COUNT(*) FROM questions q WHERE q.service_id = s.id) AS question_count,
                    (SELECT COUNT(*) FROM questions q WHERE q.service_id = s.id AND q.is_active = 1) AS active_question_count,
                    (SELECT COUNT(DISTINCT rs.request_id) FROM request_services rs WHERE rs.service_id = s.id) AS request_count
             FROM services s ORDER BY s.sort_order, s.name, s.id'
        )->fetchAll();
        return array_map([self::class, 'castService'], $rows);
    }

    public function service(int $id): ?array
    {
        $st = $this->db->prepare(
            'SELECT s.id, s.name, s.slug, s.icon, s.short_description, s.description, s.sort_order, s.is_active, s.created_at, s.updated_at,
                    (SELECT COUNT(*) FROM questions q WHERE q.service_id = s.id) AS question_count,
                    (SELECT COUNT(*) FROM questions q WHERE q.service_id = s.id AND q.is_active = 1) AS active_question_count,
                    (SELECT COUNT(DISTINCT rs.request_id) FROM request_services rs WHERE rs.service_id = s.id) AS request_count
             FROM services s WHERE s.id = ?'
        );
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : self::castService($row);
    }

    /** Service with all questions (incl. inactive) and their options (incl. inactive). */
    public function serviceDetail(int $id): ?array
    {
        $service = $this->service($id);
        if ($service === null) {
            return null;
        }
        $service['questions'] = $this->questionsOf($id);
        return $service;
    }

    public function createService(array $d): array
    {
        $this->assertSlugFree($d['slug'], 0);
        $max = (int) $this->db->query('SELECT COALESCE(MAX(sort_order), 0) FROM services')->fetchColumn();
        $this->write(fn() => $this->db->prepare(
            'INSERT INTO services (name, slug, icon, short_description, description, sort_order, is_active) VALUES (?, ?, ?, ?, ?, ?, ?)'
        )->execute([$d['name'], $d['slug'], $d['icon'], $d['short_description'], $d['description'], $max + 10, $d['is_active'] ? 1 : 0]));
        return $this->serviceDetail((int) $this->db->lastInsertId());
    }

    public function updateService(int $id, array $d): array
    {
        $current = $this->service($id) ?? throw new HttpException('Dienstleistung nicht gefunden.', 404);
        $slug = $d['slug'] ?? $current['slug'];
        $this->assertSlugFree($slug, $id);
        $this->write(fn() => $this->db->prepare(
            'UPDATE services SET name = ?, slug = ?, icon = ?, short_description = ?, description = ? WHERE id = ?'
        )->execute([$d['name'], $slug, $d['icon'], $d['short_description'], $d['description'], $id]));
        return $this->serviceDetail($id);
    }

    public function setServiceActive(int $id, bool $active): array
    {
        $this->service($id) ?? throw new HttpException('Dienstleistung nicht gefunden.', 404);
        $this->db->prepare('UPDATE services SET is_active = ? WHERE id = ?')->execute([$active ? 1 : 0, $id]);
        return $this->serviceDetail($id);
    }

    public function deleteService(int $id): void
    {
        $service = $this->service($id) ?? throw new HttpException('Dienstleistung nicht gefunden.', 404);
        if ($service['request_count'] > 0) {
            throw new HttpException(self::usedText('Diese Dienstleistung', $service['request_count']), 409);
        }
        $this->db->prepare('DELETE FROM services WHERE id = ?')->execute([$id]); // questions and options cascade
    }

    /** @param list<int> $ids every service id, in the new order */
    public function reorderServices(array $ids): array
    {
        $all = array_map('intval', $this->db->query('SELECT id FROM services')->fetchAll(PDO::FETCH_COLUMN));
        $this->reorder('services', $ids, $all);
        return $this->services();
    }

    // ---------------------------------------------------------------- questions

    public function question(int $id): ?array
    {
        $st = $this->db->prepare(self::QUESTION_SELECT . ' WHERE q.id = ?');
        $st->execute([$id]);
        $row = $st->fetch();
        if ($row === false) {
            return null;
        }
        $question = self::castQuestion($row);
        $question['options'] = $this->optionsOf([$id])[$id] ?? [];
        return $question;
    }

    public function createQuestion(int $serviceId, array $d): array
    {
        $this->service($serviceId) ?? throw new HttpException('Dienstleistung nicht gefunden.', 404);
        $st = $this->db->prepare('SELECT COALESCE(MAX(sort_order), 0) FROM questions WHERE service_id = ?');
        $st->execute([$serviceId]);
        $sort = (int) $st->fetchColumn() + 10;
        $this->write(fn() => $this->db->prepare(
            'INSERT INTO questions (service_id, label, help_text, placeholder, field_type, category, unit, min_value, max_value, is_required, sort_order, is_active)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)'
        )->execute([
            $serviceId, $d['label'], $d['help_text'], $d['placeholder'], $d['field_type'], $d['category'], $d['unit'],
            $d['min_value'], $d['max_value'], $d['is_required'] ? 1 : 0, $sort, $d['is_active'] ? 1 : 0,
        ]));
        return $this->question((int) $this->db->lastInsertId());
    }

    /** The field type of a question with answers is fixed: old answers would no longer fit. */
    public function updateQuestion(int $id, array $d): array
    {
        $current = $this->question($id) ?? throw new HttpException('Frage nicht gefunden.', 404);
        if ($d['field_type'] !== $current['field_type'] && $current['answer_count'] > 0) {
            throw new HttpException(
                'Der Feldtyp kann nicht mehr geändert werden, weil die Frage bereits beantwortet wurde. Bitte eine neue Frage anlegen und diese deaktivieren.',
                409,
                ['field_type' => 'Frage wurde bereits beantwortet.']
            );
        }
        $this->write(fn() => $this->db->prepare(
            'UPDATE questions SET label = ?, help_text = ?, placeholder = ?, field_type = ?, category = ?, unit = ?, min_value = ?, max_value = ?, is_required = ? WHERE id = ?'
        )->execute([
            $d['label'], $d['help_text'], $d['placeholder'], $d['field_type'], $d['category'], $d['unit'],
            $d['min_value'], $d['max_value'], $d['is_required'] ? 1 : 0, $id,
        ]));
        return $this->question($id);
    }

    public function setQuestionActive(int $id, bool $active): array
    {
        $this->question($id) ?? throw new HttpException('Frage nicht gefunden.', 404);
        $this->db->prepare('UPDATE questions SET is_active = ? WHERE id = ?')->execute([$active ? 1 : 0, $id]);
        return $this->question($id);
    }

    public function deleteQuestion(int $id): void
    {
        $question = $this->question($id) ?? throw new HttpException('Frage nicht gefunden.', 404);
        if ($question['answer_count'] > 0) {
            throw new HttpException(self::usedText('Diese Frage', $question['answer_count']), 409);
        }
        $this->db->prepare('DELETE FROM questions WHERE id = ?')->execute([$id]); // options cascade
    }

    public function reorderQuestions(int $serviceId, array $ids): array
    {
        $this->service($serviceId) ?? throw new HttpException('Dienstleistung nicht gefunden.', 404);
        $st = $this->db->prepare('SELECT id FROM questions WHERE service_id = ?');
        $st->execute([$serviceId]);
        $this->reorder('questions', $ids, array_map('intval', $st->fetchAll(PDO::FETCH_COLUMN)));
        return $this->serviceDetail($serviceId);
    }

    // ---------------------------------------------------------------- options

    public function option(int $id): ?array
    {
        $st = $this->db->prepare(self::OPTION_SELECT . ' WHERE o.id = ?');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : self::castOption($row);
    }

    public function createOption(int $questionId, string $label, ?string $value, bool $active): array
    {
        $question = $this->question($questionId) ?? throw new HttpException('Frage nicht gefunden.', 404);
        if (!in_array($question['field_type'], self::CHOICE_TYPES, true)) {
            throw new HttpException('Antwortoptionen gibt es nur bei Auswahlfragen.', 409, ['question_id' => 'Keine Auswahlfrage.']);
        }
        if ($value === null) {
            $value = $this->freeValue($questionId, self::valueFromLabel($label));
        } elseif ($this->valueTaken($questionId, $value, 0)) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 409, ['value' => 'Dieser Schlüssel ist bei dieser Frage schon vergeben.']);
        }
        $st = $this->db->prepare('SELECT COALESCE(MAX(sort_order), 0) FROM question_options WHERE question_id = ?');
        $st->execute([$questionId]);
        $sort = (int) $st->fetchColumn() + 10;
        $this->write(fn() => $this->db->prepare(
            'INSERT INTO question_options (question_id, label, value, sort_order, is_active) VALUES (?, ?, ?, ?, ?)'
        )->execute([$questionId, $label, $value, $sort, $active ? 1 : 0]));
        return $this->option((int) $this->db->lastInsertId());
    }

    /** Only the label changes; the value is the stable key of stored answers. */
    public function updateOption(int $id, string $label): array
    {
        $this->option($id) ?? throw new HttpException('Antwortoption nicht gefunden.', 404);
        $this->write(fn() => $this->db->prepare('UPDATE question_options SET label = ? WHERE id = ?')->execute([$label, $id]));
        return $this->option($id);
    }

    public function setOptionActive(int $id, bool $active): array
    {
        $this->option($id) ?? throw new HttpException('Antwortoption nicht gefunden.', 404);
        $this->db->prepare('UPDATE question_options SET is_active = ? WHERE id = ?')->execute([$active ? 1 : 0, $id]);
        return $this->option($id);
    }

    public function deleteOption(int $id): void
    {
        $option = $this->option($id) ?? throw new HttpException('Antwortoption nicht gefunden.', 404);
        if ($option['answer_count'] > 0) {
            throw new HttpException(self::usedText('Diese Antwortoption', $option['answer_count']), 409);
        }
        $this->db->prepare('DELETE FROM question_options WHERE id = ?')->execute([$id]);
    }

    public function reorderOptions(int $questionId, array $ids): array
    {
        $this->question($questionId) ?? throw new HttpException('Frage nicht gefunden.', 404);
        $st = $this->db->prepare('SELECT id FROM question_options WHERE question_id = ?');
        $st->execute([$questionId]);
        $this->reorder('question_options', $ids, array_map('intval', $st->fetchAll(PDO::FETCH_COLUMN)));
        return $this->question($questionId);
    }

    // ---------------------------------------------------------------- helpers

    private const QUESTION_SELECT = 'SELECT q.id, q.service_id, q.label, q.help_text, q.placeholder, q.field_type, q.category, q.unit,
            q.min_value, q.max_value, q.is_required, q.sort_order, q.is_active,
            (SELECT COUNT(DISTINCT a.request_id) FROM request_answers a WHERE a.question_id = q.id) AS answer_count
        FROM questions q';

    private const OPTION_SELECT = 'SELECT o.id, o.question_id, o.label, o.value, o.sort_order, o.is_active,
            (SELECT COUNT(*) FROM request_answers a WHERE a.option_id = o.id) AS answer_count
        FROM question_options o';

    private function questionsOf(int $serviceId): array
    {
        $st = $this->db->prepare(self::QUESTION_SELECT . ' WHERE q.service_id = ? ORDER BY q.sort_order, q.id');
        $st->execute([$serviceId]);
        $questions = array_map([self::class, 'castQuestion'], $st->fetchAll());
        $options = $this->optionsOf(array_column($questions, 'id'));
        foreach ($questions as &$q) {
            $q['options'] = $options[$q['id']] ?? [];
        }
        return $questions;
    }

    /** @param list<int> $questionIds @return array<int, list<array>> */
    private function optionsOf(array $questionIds): array
    {
        if ($questionIds === []) {
            return [];
        }
        $marks = implode(',', array_fill(0, count($questionIds), '?'));
        $st = $this->db->prepare(self::OPTION_SELECT . " WHERE o.question_id IN ({$marks}) ORDER BY o.sort_order, o.id");
        $st->execute(array_values($questionIds));
        $by = [];
        foreach ($st->fetchAll() as $row) {
            $by[(int) $row['question_id']][] = self::castOption($row);
        }
        return $by;
    }

    /**
     * Sets sort_order 10, 20, … in the given order. $ids must contain each of
     * $all exactly once (the list may be stale when two admins edit at once).
     */
    private function reorder(string $table, array $ids, array $all): void
    {
        $given = $ids;
        sort($given);
        sort($all);
        if ($given !== $all) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['ids' => 'Die Liste muss jeden Eintrag genau einmal enthalten. Bitte die Seite neu laden.']);
        }
        $this->db->beginTransaction();
        try {
            $st = $this->db->prepare("UPDATE {$table} SET sort_order = ? WHERE id = ?"); // $table: fixed names from this class only
            foreach (array_values($ids) as $i => $id) {
                $st->execute([($i + 1) * 10, $id]);
            }
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    private function assertSlugFree(string $slug, int $ignoreId): void
    {
        $st = $this->db->prepare('SELECT COUNT(*) FROM services WHERE slug = ? AND id <> ?');
        $st->execute([$slug, $ignoreId]);
        if ((int) $st->fetchColumn() > 0) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 409, ['slug' => 'Diese Adresse (Slug) ist bereits vergeben.']);
        }
    }

    private function valueTaken(int $questionId, string $value, int $ignoreId): bool
    {
        $st = $this->db->prepare('SELECT COUNT(*) FROM question_options WHERE question_id = ? AND value = ? AND id <> ?');
        $st->execute([$questionId, $value, $ignoreId]);
        return (int) $st->fetchColumn() > 0;
    }

    private function freeValue(int $questionId, string $base): string
    {
        $value = $base;
        for ($i = 2; $this->valueTaken($questionId, $value, 0); $i++) {
            $value = mb_substr($base, 0, 110) . "_{$i}";
        }
        return $value;
    }

    /** "Mehr als 50 m²" → "mehr_als_50_m2" */
    public static function valueFromLabel(string $label): string
    {
        $value = trim((string) preg_replace('/[^a-z0-9]+/', '_', self::transliterate($label)), '_');
        return $value === '' ? 'option' : mb_substr($value, 0, 120);
    }

    /** "Türen und Fenster" → "tueren-und-fenster" */
    public static function slugFromName(string $name): string
    {
        $slug = trim((string) preg_replace('/[^a-z0-9]+/', '-', self::transliterate($name)), '-');
        return $slug === '' ? 'leistung' : mb_substr($slug, 0, 120);
    }

    private static function transliterate(string $text): string
    {
        return strtr(mb_strtolower($text, 'UTF-8'), ['ä' => 'ae', 'ö' => 'oe', 'ü' => 'ue', 'ß' => 'ss', '²' => '2', '³' => '3', 'é' => 'e', 'è' => 'e']);
    }

    /** Runs an INSERT/UPDATE; a violated CHECK constraint (MySQL 3819, MariaDB 4025) becomes a 422. */
    private function write(callable $statement): void
    {
        try {
            $statement();
        } catch (PDOException $e) {
            if (in_array((int) ($e->errorInfo[1] ?? 0), [3819, 4025], true)) { // MySQL / MariaDB
                throw new HttpException('Malerarbeiten und Streichen bietet BROVIAL nicht an.', 422, ['name' => 'Begriff nicht erlaubt.']);
            }
            throw $e;
        }
    }

    private static function usedText(string $what, int $count): string
    {
        $times = $count === 1 ? 'einer Anfrage' : "{$count} Anfragen";
        return "{$what} wird in {$times} verwendet und kann deshalb nicht gelöscht werden. Bitte stattdessen deaktivieren.";
    }

    private static function castService(array $s): array
    {
        foreach (['id', 'sort_order', 'question_count', 'active_question_count', 'request_count'] as $k) {
            $s[$k] = (int) $s[$k];
        }
        $s['is_active'] = (int) $s['is_active'] === 1;
        return $s;
    }

    private static function castQuestion(array $q): array
    {
        foreach (['id', 'service_id', 'sort_order', 'answer_count'] as $k) {
            $q[$k] = (int) $q[$k];
        }
        $q['is_required'] = (int) $q['is_required'] === 1;
        $q['is_active'] = (int) $q['is_active'] === 1;
        $q['min_value'] = $q['min_value'] === null ? null : (float) $q['min_value'];
        $q['max_value'] = $q['max_value'] === null ? null : (float) $q['max_value'];
        $q['unit_label'] = $q['unit'] === null ? null : Question::UNIT_LABELS[$q['unit']];
        return $q;
    }

    private static function castOption(array $o): array
    {
        foreach (['id', 'question_id', 'sort_order', 'answer_count'] as $k) {
            $o[$k] = (int) $o[$k];
        }
        $o['is_active'] = (int) $o['is_active'] === 1;
        return $o;
    }
}
