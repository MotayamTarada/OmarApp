<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use PDO;

final class Service
{
    private const SELECT = 'SELECT s.id, s.name, s.slug, s.icon, s.short_description, s.description, s.sort_order,
            (SELECT COUNT(*) FROM questions q WHERE q.service_id = s.id AND q.is_active = 1) AS question_count
        FROM services s';

    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /** Active services in catalog order. */
    public function allActive(): array
    {
        $st = $this->db->prepare(self::SELECT . ' WHERE s.is_active = 1 ORDER BY s.sort_order, s.name');
        $st->execute();
        return array_map([self::class, 'cast'], $st->fetchAll());
    }

    public function findActive(int $id): ?array
    {
        $st = $this->db->prepare(self::SELECT . ' WHERE s.id = ? AND s.is_active = 1');
        $st->execute([$id]);
        $row = $st->fetch();
        return $row === false ? null : self::cast($row);
    }

    private static function cast(array $row): array
    {
        $row['question_count'] = (int) $row['question_count'];
        return $row;
    }
}
