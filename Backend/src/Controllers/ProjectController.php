<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\Config;
use Brovial\Helpers\Database;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\ImageSanitizer;
use Brovial\Helpers\MediaStorage;
use Brovial\Helpers\Params;
use Brovial\Helpers\Request;
use Brovial\Helpers\Validator;
use Brovial\Middleware\Auth;
use Brovial\Models\Project;
use Throwable;

/**
 * Portfolio ("Referenzen").
 *   Public: GET /api/projects?service_id=, GET /api/projects/{id},
 *           GET /api/projects/{id}/images/{image_id}?size=thumb   (published only; admins also see drafts)
 *   Admin:  GET|POST /api/admin/projects, PUT /api/admin/projects/order,
 *           GET|PUT|DELETE /api/admin/projects/{id}, POST /api/admin/projects/{id}/publish|unpublish,
 *           POST /api/admin/projects/{id}/images (multipart "file"), PUT /api/admin/projects/{id}/images/order,
 *           PUT|DELETE /api/admin/projects/{id}/images/{image_id}
 */
final class ProjectController
{
    private const PHOTO_MAX_SIDE = 1920;
    private const THUMB_MAX_SIDE = 640;
    private const IMAGE_TYPES = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
    private const IMAGE_EXTENSIONS = ['jpg', 'jpeg', 'png', 'webp'];
    private const PAINTING = '/maler|streich/iu';
    private const PAINTING_MESSAGE = 'Malerarbeiten und Streichen bietet BROVIAL nicht an.';

    // ---------------------------------------------------------------- public

    public function index(array $params): void
    {
        $serviceId = isset($_GET['service_id']) ? Params::positiveInt('service_id', 0, 999999999) : null;
        jsonResponse(true, 'OK', ['projects' => (new Project())->list(true, $serviceId)]);
    }

    public function show(array $params): void
    {
        $project = (new Project())->find($params['id'], true) ?? throw new HttpException('Referenz nicht gefunden.', 404);
        jsonResponse(true, 'OK', ['project' => $project]);
    }

    /** Photo of a published project for everyone; photos of drafts only for admins. */
    public function image(array $params): void
    {
        $file = (new Project())->imageFile($params['id'], $params['image_id']);
        if ($file === null) {
            throw new HttpException('Foto nicht gefunden.', 404);
        }
        $published = (int) $file['is_published'] === 1;
        if (!$published) {
            $user = Request::bearerToken() === null ? null : Auth::user();
            if ($user === null || $user['role'] !== 'admin') {
                throw new HttpException('Foto nicht gefunden.', 404);
            }
        }
        $relative = ($_GET['size'] ?? '') === 'thumb' ? $file['thumb_path'] : $file['file_path'];
        $path = MediaStorage::portfolioAbsolutePath($relative);
        if (!is_file($path)) {
            error_log("BROVIAL portfolio photo missing on disk: {$relative}");
            throw new HttpException('Foto nicht gefunden.', 404);
        }
        while (ob_get_level() > 0) {
            ob_end_clean();
        }
        header('Content-Type: ' . $file['mime_type']);
        header('Content-Length: ' . filesize($path));
        header('X-Content-Type-Options: nosniff');
        header("Content-Security-Policy: default-src 'none'; sandbox");
        // File names are random and never reused, so published photos can be cached for long.
        header($published ? 'Cache-Control: public, max-age=604800, immutable' : 'Cache-Control: private, no-store');
        readfile($path);
        exit;
    }

    // ---------------------------------------------------------------- admin

    public function adminIndex(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'OK', ['projects' => (new Project())->list(false), 'max_images' => Project::MAX_IMAGES]);
    }

    public function adminShow(array $params): void
    {
        Auth::requireRole(['admin']);
        $project = (new Project())->find($params['id'], false) ?? throw new HttpException('Referenz nicht gefunden.', 404);
        jsonResponse(true, 'OK', ['project' => $project]);
    }

    public function create(array $params): void
    {
        $admin = Auth::requireRole(['admin']);
        $project = (new Project())->create(self::input(Request::json()), (int) $admin['id']);
        jsonResponse(true, 'Referenz angelegt.', ['project' => $project], 201);
    }

    public function update(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Referenz gespeichert.', ['project' => (new Project())->update($params['id'], self::input(Request::json()))]);
    }

    public function publish(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Referenz veröffentlicht.', ['project' => (new Project())->setPublished($params['id'], true)]);
    }

    public function unpublish(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Referenz ausgeblendet.', ['project' => (new Project())->setPublished($params['id'], false)]);
    }

    public function delete(array $params): void
    {
        Auth::requireRole(['admin']);
        (new Project())->delete($params['id']);
        jsonResponse(true, 'Referenz gelöscht.', ['id' => $params['id']]);
    }

    public function reorder(array $params): void
    {
        Auth::requireRole(['admin']);
        $projects = new Project();
        $projects->reorder(self::ids(Request::json()));
        jsonResponse(true, 'Reihenfolge gespeichert.', ['projects' => $projects->list(false)]);
    }

    /**
     * Photo upload (multipart, field "file"): JPG, PNG or WebP by content, at most
     * uploads.max_image_bytes. Location and all other metadata are removed, the
     * orientation is applied, and a photo (≤ 1920 px) and a preview (≤ 640 px)
     * are stored under random names.
     */
    public function uploadImage(array $params): void
    {
        Auth::requireRole(['admin']);
        $projects = new Project();
        $projects->find($params['id'], false) ?? throw new HttpException('Referenz nicht gefunden.', 404);

        $file = MediaController::uploadedFile();
        $size = (int) @filesize($file['tmp_name']);
        if ($size < 1) {
            throw new HttpException('Die Datei ist leer.', 422, ['file' => 'Die Datei ist leer.']);
        }
        $typeError = 'Bitte ein Foto als JPG, PNG oder WebP hochladen.';
        if (!in_array(strtolower(pathinfo((string) $file['name'], PATHINFO_EXTENSION)), self::IMAGE_EXTENSIONS, true)) {
            throw new HttpException($typeError, 415);
        }
        $mime = MediaStorage::detectMime($file['tmp_name']);
        $extension = self::IMAGE_TYPES[$mime] ?? null;
        $info = $extension === null ? false : @getimagesize($file['tmp_name']);
        if ($extension === null || $info === false || ($info['mime'] ?? '') !== $mime) {
            throw new HttpException($typeError, 415);
        }
        $max = (int) Config::get('uploads.max_image_bytes');
        if ($size > $max) {
            throw new HttpException('Fotos dürfen höchstens ' . intdiv($max, 1024 * 1024) . ' MB groß sein.', 413);
        }
        if (!ImageSanitizer::isAvailable()) {
            error_log('BROVIAL: GD extension not loaded, portfolio photo refused (cannot strip EXIF).');
            throw new HttpException('Fotos können derzeit nicht verarbeitet werden. Bitte versuchen Sie es später erneut.', 503);
        }

        ImageSanitizer::sanitize($file['tmp_name'], $mime);
        [$photoRel, $thumbRel] = MediaStorage::newPortfolioPaths($params['id'], $extension);
        $photo = MediaStorage::portfolioAbsolutePath($photoRel);
        $thumb = MediaStorage::portfolioAbsolutePath($thumbRel);
        MediaStorage::ensureDirectory($photo);
        try {
            [$width, $height] = ImageSanitizer::resizedCopy($file['tmp_name'], $photo, $mime, self::PHOTO_MAX_SIDE);
            ImageSanitizer::resizedCopy($file['tmp_name'], $thumb, $mime, self::THUMB_MAX_SIDE);
            clearstatcache();
            $image = $projects->addImage($params['id'], $photoRel, $thumbRel, $mime, $width, $height, (int) filesize($photo));
        } catch (Throwable $e) {
            @unlink($photo);
            @unlink($thumb);
            throw $e;
        }
        jsonResponse(true, 'Foto hochgeladen.', ['image' => $image], 201);
    }

    public function updateImage(array $params): void
    {
        Auth::requireRole(['admin']);
        $input = Request::json();
        $v = (new Validator($input))->string('caption', false, 255);
        self::noPainting($input, ['caption'], $v);
        $clean = $v->validate();
        jsonResponse(true, 'Foto gespeichert.', ['image' => (new Project())->updateCaption($params['id'], $params['image_id'], $clean['caption'])]);
    }

    public function deleteImage(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Foto gelöscht.', ['project' => (new Project())->deleteImage($params['id'], $params['image_id'])]);
    }

    public function reorderImages(array $params): void
    {
        Auth::requireRole(['admin']);
        jsonResponse(true, 'Reihenfolge gespeichert.', ['project' => (new Project())->reorderImages($params['id'], self::ids(Request::json()))]);
    }

    // ---------------------------------------------------------------- input

    private static function input(array $input): array
    {
        $v = (new Validator($input))
            ->string('title', true, 150, 2)
            ->text('description', false, 5000)
            ->string('city', false, 100)
            ->date('completed_on', false);
        $serviceId = $input['service_id'] ?? null;
        if ($serviceId !== null) {
            $st = Database::connection()->prepare('SELECT COUNT(*) FROM services WHERE id = ?');
            $st->execute([is_int($serviceId) ? $serviceId : 0]);
            if (!is_int($serviceId) || (int) $st->fetchColumn() === 0) {
                $v->addError('service_id', 'Unbekannte Leistung.');
            }
        }
        self::noPainting($input, ['title', 'description'], $v);
        $clean = $v->validate();
        if ($clean['completed_on'] !== null && $clean['completed_on'] > date('Y-m-d')) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['completed_on' => 'Das Datum darf nicht in der Zukunft liegen.']);
        }
        $clean['service_id'] = $serviceId;
        return $clean;
    }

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
        if (!is_array($ids) || $ids === [] || count($ids) > 500 || array_filter($ids, static fn($id) => !is_int($id)) !== [] || count(array_unique($ids)) !== count($ids)) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['ids' => 'Bitte eine Liste eindeutiger IDs angeben.']);
        }
        return array_values($ids);
    }
}
