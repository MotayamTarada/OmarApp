<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use PDO;

/** Dynamic form questions with their answer options. */
final class Question
{
    public const UNIT_LABELS = ['m2' => 'm²', 'm' => 'm', 'stueck' => 'Stück'];
    private const CHOICE_TYPES = ['single_choice', 'multi_choice'];

    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /** Active questions of one service, ordered, each with its active options. */
    public function forService(int $serviceId): array
    {
        $st = $this->db->prepare(
            'SELECT id, service_id, label, help_text, placeholder, field_type, category, unit,
                    min_value, max_value, is_required, sort_order
             FROM questions
             WHERE service_id = ? AND is_active = 1
             ORDER BY sort_order, id'
        );
        $st->execute([$serviceId]);
        $questions = $st->fetchAll();
        if ($questions === []) {
            return [];
        }

        $st = $this->db->prepare(
            'SELECT o.id, o.question_id, o.label, o.value
             FROM question_options o
             JOIN questions q ON q.id = o.question_id
             WHERE q.service_id = ? AND q.is_active = 1 AND o.is_active = 1
             ORDER BY o.question_id, o.sort_order, o.id'
        );
        $st->execute([$serviceId]);
        $optionsByQuestion = [];
        foreach ($st->fetchAll() as $option) {
            $qid = $option['question_id'];
            unset($option['question_id']);
            $optionsByQuestion[$qid][] = $option;
        }

        $result = [];
        foreach ($questions as $q) {
            $isChoice = in_array($q['field_type'], self::CHOICE_TYPES, true);
            $options = $isChoice ? ($optionsByQuestion[$q['id']] ?? []) : [];

            // A choice question without any active option cannot be answered: hide it.
            if ($isChoice && $options === []) {
                continue;
            }

            $result[] = [
                'id'          => $q['id'],
                'service_id'  => $q['service_id'],
                'label'       => $q['label'],
                'help_text'   => $q['help_text'],
                'placeholder' => $q['placeholder'],
                'field_type'  => $q['field_type'],
                'category'    => $q['category'],
                'unit'        => $q['unit'],
                'unit_label'  => $q['unit'] !== null ? self::UNIT_LABELS[$q['unit']] : null,
                'min_value'   => $q['min_value'] !== null ? (float) $q['min_value'] : null,
                'max_value'   => $q['max_value'] !== null ? (float) $q['max_value'] : null,
                'is_required' => (int) $q['is_required'] === 1,
                'sort_order'  => $q['sort_order'],
                'options'     => $options,
            ];
        }
        return $result;
    }
}
