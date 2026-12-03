<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\MediaStorage;
use PDO;
use RuntimeException;
use Throwable;

/** Photos and videos attached to a request (table request_media). */
final class RequestMedia
{
    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /**
     * Moves an uploaded file into storage and records it. The request row is
     * locked while counting, so parallel uploads cannot exceed $maxFiles.
     *
     * @throws HttpException 409 when the request already has $maxFiles files
     */
    public function store(
        int $requestId,
        int $userId,
        string $uploadedTmp,
        string $mime,
        string $extension,
        string $mediaType,
        string $originalName,
        int $size,
        int $maxFiles
    ): array {
        $relative = MediaStorage::newRelativePath($requestId, $extension);
        $absolute = MediaStorage::absolutePath($relative);
        MediaStorage::ensureDirectory($absolute);

        $this->db->beginTransaction();
        try {
            $this->db->prepare('SELECT id FROM requests WHERE id = ? FOR UPDATE')->execute([$requestId]);

            $st = $this->db->prepare('SELECT COUNT(*) FROM request_media WHERE request_id = ?');
            $st->execute([$requestId]);
            if ((int) $st->fetchColumn() >= $maxFiles) {
                throw new HttpException("Pro Anfrage sind höchstens {$maxFiles} Dateien möglich.", 409);
            }

            if (!move_uploaded_file($uploadedTmp, $absolute)) {
                throw new RuntimeException('move_uploaded_file failed');
            }

            $this->db->prepare(
                'INSERT INTO request_media (request_id, uploaded_by, media_type, file_path, original_name, mime_type, size_bytes)
                 VALUES (?, ?, ?, ?, ?, ?, ?)'
            )->execute([$requestId, $userId, $mediaType, $relative, $originalName, $mime, $size]);
            $id = (int) $this->db->lastInsertId();

            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            if (is_file($absolute)) {
                unlink($absolute);
            }
            throw $e;
        }

        return self::toPublic($this->find($requestId, $id));
    }

    /** Public fields of one file of a request, or null. */
    public function find(int $requestId, int $mediaId): ?array
    {
        $st = $this->db->prepare(
            'SELECT id, request_id, media_type, file_path, original_name, mime_type, size_bytes, created_at
             FROM request_media WHERE id = ? AND request_id = ?'
        );
        $st->execute([$mediaId, $requestId]);
        $row = $st->fetch();
        return $row === false ? null : $row;
    }

    /** @return list<array<string,mixed>> public fields of all files of a request */
    public function listForRequest(int $requestId): array
    {
        $st = $this->db->prepare(
            'SELECT id, request_id, media_type, file_path, original_name, mime_type, size_bytes, created_at
             FROM request_media WHERE request_id = ? ORDER BY id'
        );
        $st->execute([$requestId]);
        return array_map([self::class, 'toPublic'], $st->fetchAll());
    }

    /** Hides the storage path; adds the API URL (relative to /api). */
    public static function toPublic(array $row): array
    {
        return [
            'id'            => $row['id'],
            'media_type'    => $row['media_type'],
            'original_name' => $row['original_name'],
            'mime_type'     => $row['mime_type'],
            'size_bytes'    => $row['size_bytes'],
            'created_at'    => $row['created_at'],
            'url'           => "/requests/{$row['request_id']}/media/{$row['id']}",
        ];
    }
}
