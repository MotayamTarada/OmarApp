<?php

declare(strict_types=1);

namespace Brovial\Models;

use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\MediaStorage;
use PDO;
use PDOException;
use Throwable;

/**
 * Portfolio ("Referenzen"): finished jobs the admin shows publicly, each with
 * a title, description, optional service / city / date and up to 20 photos.
 * Only published projects (with at least one photo) are visible to visitors.
 * Photo files live under uploads/portfolio/p<id>/ with random names.
 */
final class Project
{
    public const MAX_IMAGES = 20;

    private const SELECT = 'SELECT p.id, p.title, p.description, p.service_id, s.name AS service_name, s.icon AS service_icon,
            p.city, p.completed_on, p.is_published, p.sort_order, p.created_at, p.updated_at
        FROM projects p LEFT JOIN services s ON s.id = p.service_id';

    private PDO $db;

    public function __construct(?PDO $db = null)
    {
        $this->db = $db ?? Database::connection();
    }

    /** @return list<array> newest sort order first, each with its photos */
    public function list(bool $publishedOnly, ?int $serviceId = null): array
    {
        $where = [];
        $args = [];
        if ($publishedOnly) {
            $where[] = 'p.is_published = 1';
        }
        if ($serviceId !== null) {
            $where[] = 'p.service_id = ?';
            $args[] = $serviceId;
        }
        $st = $this->db->prepare(self::SELECT . ($where === [] ? '' : ' WHERE ' . implode(' AND ', $where)) . ' ORDER BY p.sort_order, p.id DESC');
        $st->execute($args);
        $projects = array_map([self::class, 'cast'], $st->fetchAll());
        $images = $this->imagesOf(array_column($projects, 'id'));
        foreach ($projects as &$p) {
            $p['images'] = $images[$p['id']] ?? [];
        }
        return $projects;
    }

    public function find(int $id, bool $publishedOnly): ?array
    {
        $st = $this->db->prepare(self::SELECT . ' WHERE p.id = ?' . ($publishedOnly ? ' AND p.is_published = 1' : ''));
        $st->execute([$id]);
        $row = $st->fetch();
        if ($row === false) {
            return null;
        }
        $project = self::cast($row);
        $project['images'] = $this->imagesOf([$id])[$id] ?? [];
        return $project;
    }

    public function create(array $d, int $adminId): array
    {
        $max = (int) $this->db->query('SELECT COALESCE(MIN(sort_order), 0) FROM projects')->fetchColumn();
        $this->write(fn() => $this->db->prepare(
            'INSERT INTO projects (title, description, service_id, city, completed_on, is_published, sort_order, created_by) VALUES (?, ?, ?, ?, ?, 0, ?, ?)'
        )->execute([$d['title'], $d['description'], $d['service_id'], $d['city'], $d['completed_on'], $max - 10, $adminId]));
        return $this->find((int) $this->db->lastInsertId(), false);
    }

    public function update(int $id, array $d): array
    {
        $this->find($id, false) ?? throw new HttpException('Referenz nicht gefunden.', 404);
        $this->write(fn() => $this->db->prepare(
            'UPDATE projects SET title = ?, description = ?, service_id = ?, city = ?, completed_on = ? WHERE id = ?'
        )->execute([$d['title'], $d['description'], $d['service_id'], $d['city'], $d['completed_on'], $id]));
        return $this->find($id, false);
    }

    /** Publishing needs at least one photo. */
    public function setPublished(int $id, bool $published): array
    {
        $project = $this->find($id, false) ?? throw new HttpException('Referenz nicht gefunden.', 404);
        if ($published && $project['images'] === []) {
            throw new HttpException('Bitte zuerst mindestens ein Foto hochladen.', 409, ['images' => 'Mindestens ein Foto nötig.']);
        }
        $this->db->prepare('UPDATE projects SET is_published = ? WHERE id = ?')->execute([$published ? 1 : 0, $id]);
        return $this->find($id, false);
    }

    public function delete(int $id): void
    {
        $project = $this->find($id, false) ?? throw new HttpException('Referenz nicht gefunden.', 404);
        $files = $this->filesOf($id);
        $this->db->prepare('DELETE FROM projects WHERE id = ?')->execute([$id]); // photo rows cascade
        foreach ($files as $relative) {
            self::unlinkQuietly($relative);
        }
        @rmdir(dirname(MediaStorage::portfolioAbsolutePath(MediaStorage::newPortfolioPaths($project['id'], 'jpg')[0])));
    }

    /** @param list<int> $ids every project id in the new order */
    public function reorder(array $ids): void
    {
        $all = array_map('intval', $this->db->query('SELECT id FROM projects')->fetchAll(PDO::FETCH_COLUMN));
        $this->reorderRows('projects', $ids, $all);
    }

    // ---------------------------------------------------------------- photos

    /**
     * Stores an already sanitized photo (photo + preview written by the caller to
     * the paths given). Enforces the photo limit under a lock on the project row.
     */
    public function addImage(int $projectId, string $photoRel, string $thumbRel, string $mime, int $width, int $height, int $size): array
    {
        $this->db->beginTransaction();
        try {
            $st = $this->db->prepare('SELECT id FROM projects WHERE id = ? FOR UPDATE');
            $st->execute([$projectId]);
            if ($st->fetchColumn() === false) {
                throw new HttpException('Referenz nicht gefunden.', 404);
            }
            $st = $this->db->prepare('SELECT COUNT(*), COALESCE(MAX(sort_order), 0) FROM project_images WHERE project_id = ?');
            $st->execute([$projectId]);
            [$count, $maxSort] = array_map('intval', $st->fetch(PDO::FETCH_NUM));
            if ($count >= self::MAX_IMAGES) {
                throw new HttpException('Pro Referenz sind höchstens ' . self::MAX_IMAGES . ' Fotos möglich.', 409);
            }
            $this->db->prepare(
                'INSERT INTO project_images (project_id, file_path, thumb_path, mime_type, width, height, file_size, sort_order) VALUES (?, ?, ?, ?, ?, ?, ?, ?)'
            )->execute([$projectId, $photoRel, $thumbRel, $mime, $width, $height, $size, $maxSort + 10]);
            $id = (int) $this->db->lastInsertId();
            $this->db->commit();
        } catch (Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
        return $this->image($projectId, $id) ?? throw new HttpException('Foto nicht gefunden.', 404);
    }

    public function image(int $projectId, int $imageId): ?array
    {
        $st = $this->db->prepare('SELECT * FROM project_images WHERE id = ? AND project_id = ?');
        $st->execute([$imageId, $projectId]);
        $row = $st->fetch();
        return $row === false ? null : self::castImage($row);
    }

    /** Stored row with file paths (for serving), or null. */
    public function imageFile(int $projectId, int $imageId): ?array
    {
        $st = $this->db->prepare('SELECT i.file_path, i.thumb_path, i.mime_type, p.is_published FROM project_images i JOIN projects p ON p.id = i.project_id WHERE i.id = ? AND i.project_id = ?');
        $st->execute([$imageId, $projectId]);
        $row = $st->fetch();
        return $row === false ? null : $row;
    }

    public function updateCaption(int $projectId, int $imageId, ?string $caption): array
    {
        $this->image($projectId, $imageId) ?? throw new HttpException('Foto nicht gefunden.', 404);
        $this->write(fn() => $this->db->prepare('UPDATE project_images SET caption = ? WHERE id = ?')->execute([$caption, $imageId]));
        return $this->image($projectId, $imageId);
    }

    /** Deleting the last photo of a published project unpublishes it. */
    public function deleteImage(int $projectId, int $imageId): array
    {
        $st = $this->db->prepare('SELECT file_path, thumb_path FROM project_images WHERE id = ? AND project_id = ?');
        $st->execute([$imageId, $projectId]);
        $row = $st->fetch();
        if ($row === false) {
            throw new HttpException('Foto nicht gefunden.', 404);
        }
        $this->db->prepare('DELETE FROM project_images WHERE id = ?')->execute([$imageId]);
        $this->db->prepare('UPDATE projects p SET p.is_published = 0 WHERE p.id = ? AND NOT EXISTS (SELECT 1 FROM project_images i WHERE i.project_id = p.id)')
            ->execute([$projectId]);
        self::unlinkQuietly($row['file_path']);
        self::unlinkQuietly($row['thumb_path']);
        return $this->find($projectId, false);
    }

    public function reorderImages(int $projectId, array $ids): array
    {
        $this->find($projectId, false) ?? throw new HttpException('Referenz nicht gefunden.', 404);
        $st = $this->db->prepare('SELECT id FROM project_images WHERE project_id = ?');
        $st->execute([$projectId]);
        $this->reorderRows('project_images', $ids, array_map('intval', $st->fetchAll(PDO::FETCH_COLUMN)));
        return $this->find($projectId, false);
    }

    // ---------------------------------------------------------------- helpers

    /** @param list<int> $projectIds @return array<int, list<array>> */
    private function imagesOf(array $projectIds): array
    {
        if ($projectIds === []) {
            return [];
        }
        $marks = implode(',', array_fill(0, count($projectIds), '?'));
        $st = $this->db->prepare("SELECT * FROM project_images WHERE project_id IN ({$marks}) ORDER BY sort_order, id");
        $st->execute(array_values($projectIds));
        $by = [];
        foreach ($st->fetchAll() as $row) {
            $by[(int) $row['project_id']][] = self::castImage($row);
        }
        return $by;
    }

    /** @return list<string> relative paths of all photo files of a project */
    private function filesOf(int $projectId): array
    {
        $st = $this->db->prepare('SELECT file_path, thumb_path FROM project_images WHERE project_id = ?');
        $st->execute([$projectId]);
        $files = [];
        foreach ($st->fetchAll() as $row) {
            $files[] = $row['file_path'];
            $files[] = $row['thumb_path'];
        }
        return $files;
    }

    private function reorderRows(string $table, array $ids, array $all): void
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

    /** A violated CHECK constraint (MySQL 3819, MariaDB 4025: painting terms) becomes a 422. */
    private function write(callable $statement): void
    {
        try {
            $statement();
        } catch (PDOException $e) {
            if (in_array((int) ($e->errorInfo[1] ?? 0), [3819, 4025], true)) { // MySQL / MariaDB
                throw new HttpException('Malerarbeiten und Streichen bietet BROVIAL nicht an.', 422, ['title' => 'Begriff nicht erlaubt.']);
            }
            throw $e;
        }
    }

    private static function unlinkQuietly(string $relative): void
    {
        try {
            $path = MediaStorage::portfolioAbsolutePath($relative);
            if (is_file($path)) {
                unlink($path);
            }
        } catch (Throwable $e) {
            error_log("BROVIAL portfolio: cannot delete {$relative}: " . $e->getMessage());
        }
    }

    private static function cast(array $p): array
    {
        $p['id'] = (int) $p['id'];
        $p['service_id'] = $p['service_id'] === null ? null : (int) $p['service_id'];
        $p['is_published'] = (int) $p['is_published'] === 1;
        $p['sort_order'] = (int) $p['sort_order'];
        return $p;
    }

    private static function castImage(array $i): array
    {
        $projectId = (int) $i['project_id'];
        $id = (int) $i['id'];
        return [
            'id'        => $id,
            'width'     => (int) $i['width'],
            'height'    => (int) $i['height'],
            'caption'   => $i['caption'],
            'url'       => "/projects/{$projectId}/images/{$id}",
            'thumb_url' => "/projects/{$projectId}/images/{$id}?size=thumb",
        ];
    }
}
