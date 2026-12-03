<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use PDO;
use PDOException;

/**
 * Customer ratings: 1–5 stars and an optional comment, only for a completed
 * request (status "abgeschlossen") and only once per request (unique key
 * request_id + customer_id; the request has exactly one customer).
 */
final class Review
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    public function forRequest(int $requestId): ?array
    {
        $st = $this->db->prepare('SELECT id, request_id, rating, comment, created_at FROM reviews WHERE request_id = ?');
        $st->execute([$requestId]);
        $row = $st->fetch();
        return $row === false ? null : self::cast($row);
    }

    /** @throws HttpException 404 (not own) / 409 (not completed, already rated) */
    public function create(int $requestId, int $customerId, int $rating, ?string $comment): array
    {
        $st = $this->db->prepare('SELECT customer_id, status, request_number FROM requests WHERE id = ?');
        $st->execute([$requestId]);
        $request = $st->fetch();
        if ($request === false || (int) $request['customer_id'] !== $customerId) {
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        if ($request['status'] !== 'abgeschlossen') {
            throw new HttpException('Eine Bewertung ist erst nach Abschluss des Auftrags möglich.', 409);
        }
        try {
            $this->db->prepare('INSERT INTO reviews (request_id, customer_id, rating, comment) VALUES (?, ?, ?, ?)')
                ->execute([$requestId, $customerId, $rating, $comment]);
        } catch (PDOException $e) {
            if ((int) ($e->errorInfo[1] ?? 0) === 1062) {
                throw new HttpException('Sie haben diesen Auftrag bereits bewertet.', 409);
            }
            throw $e;
        }
        (new Notification($this->db))->notifyAdmins(
            'review_created',
            "Neue Bewertung zu {$request['request_number']}: " . str_repeat('★', $rating) . str_repeat('☆', 5 - $rating),
            $comment === null ? null : (mb_strlen($comment) > 140 ? mb_substr($comment, 0, 140) . '…' : $comment),
            '/admin/bewertungen'
        );
        return $this->forRequest($requestId);
    }

    /**
     * Admin list, newest first, optional star filter, with the overall summary.
     * @return array{items: list<array>, total: int, summary: array{count:int, average:?float, distribution: array<string,int>}}
     */
    public function listAll(?int $rating, int $page, int $perPage): array
    {
        $where = $rating === null ? '' : 'WHERE v.rating = :rating';
        $count = $this->db->prepare("SELECT COUNT(*) FROM reviews v {$where}");
        $st = $this->db->prepare(
            "SELECT v.id, v.request_id, r.request_number, r.title AS request_title, v.rating, v.comment, v.created_at,
                    CONCAT(u.first_name, ' ', u.last_name) AS customer_name
             FROM reviews v JOIN requests r ON r.id = v.request_id JOIN users u ON u.id = v.customer_id
             {$where} ORDER BY v.created_at DESC, v.id DESC LIMIT :limit OFFSET :offset"
        );
        if ($rating !== null) {
            $count->bindValue('rating', $rating, PDO::PARAM_INT);
            $st->bindValue('rating', $rating, PDO::PARAM_INT);
        }
        $count->execute();
        $st->bindValue('limit', $perPage, PDO::PARAM_INT);
        $st->bindValue('offset', ($page - 1) * $perPage, PDO::PARAM_INT);
        $st->execute();
        return [
            'items' => array_map(static function (array $row): array {
                $row = self::cast($row);
                $row['request_id'] = (int) $row['request_id'];
                return $row;
            }, $st->fetchAll()),
            'total' => (int) $count->fetchColumn(),
            'summary' => $this->summary(),
        ];
    }

    /** @return array{count:int, average:?float, distribution: array<string,int>} */
    public function summary(): array
    {
        $distribution = ['1' => 0, '2' => 0, '3' => 0, '4' => 0, '5' => 0];
        foreach ($this->db->query('SELECT rating, COUNT(*) AS n FROM reviews GROUP BY rating')->fetchAll() as $row) {
            $distribution[(string) $row['rating']] = (int) $row['n'];
        }
        $count = array_sum($distribution);
        $sum = 0;
        foreach ($distribution as $stars => $n) {
            $sum += (int) $stars * $n;
        }
        return ['count' => $count, 'average' => $count === 0 ? null : round($sum / $count, 1), 'distribution' => $distribution];
    }

    private static function cast(array $row): array
    {
        $row['id'] = (int) $row['id'];
        $row['rating'] = (int) $row['rating'];
        return $row;
    }
}
