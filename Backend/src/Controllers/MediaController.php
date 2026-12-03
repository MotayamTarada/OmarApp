<?php

declare(strict_types=1);

namespace Brovial\Controllers;

use Brovial\Helpers\Config;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\ImageSanitizer;
use Brovial\Helpers\MediaStorage;
use Brovial\Helpers\VideoMetadataStripper;
use Brovial\Middleware\Auth;
use Brovial\Models\RequestMedia;
use Brovial\Models\ServiceRequest;

/**
 * Photos/videos of a request.
 *   POST /api/requests/{id}/media              customer (owner) uploads one file, field "file"
 *   GET  /api/requests/{id}/media/{mediaId}    owner or admin downloads it
 */
final class MediaController
{
    private const CLOSED_STATUSES = ['abgeschlossen', 'storniert'];
    private const TYPE_ERROR = 'Dieser Dateityp wird nicht unterstützt. Erlaubt sind Fotos (JPG, PNG, WebP) und Videos (MP4, MOV).';

    /** POST /api/requests/{id}/media */
    public function upload(array $params): void
    {
        $user = Auth::requireRole(['customer']);
        $request = (new ServiceRequest())->ownerAndStatus($params['id']);
        if ($request === null || (int) $request['customer_id'] !== (int) $user['id']) {
            throw new HttpException('Anfrage nicht gefunden.', 404);
        }
        if (in_array($request['status'], self::CLOSED_STATUSES, true)) {
            throw new HttpException('Zu dieser Anfrage können keine Dateien mehr hinzugefügt werden.', 409);
        }

        $file = self::uploadedFile();
        $limits = Config::get('uploads');
        $size = (int) @filesize($file['tmp_name']);
        if ($size < 1) {
            throw new HttpException('Die Datei ist leer.', 422, ['file' => 'Die Datei ist leer.']);
        }

        // 1. The client's name must have an allowed extension …
        $extension = strtolower(pathinfo((string) $file['name'], PATHINFO_EXTENSION));
        $claimedKind = MediaStorage::EXTENSIONS[$extension] ?? null;
        if ($claimedKind === null) {
            throw new HttpException(self::TYPE_ERROR, 415);
        }

        // 2. … but only the real content decides. The client's Content-Type is ignored.
        $mime = MediaStorage::detectMime($file['tmp_name']);
        if (!isset(MediaStorage::TYPES[$mime])) {
            throw new HttpException(self::TYPE_ERROR, 415);
        }
        [$storedExtension, $kind] = MediaStorage::TYPES[$mime];
        if ($kind !== $claimedKind) {
            throw new HttpException('Dateiendung und Inhalt passen nicht zusammen.', 415);
        }
        if ($kind === 'image') {
            // Must also parse as an image of the same type (rejects e.g. a JPEG header followed by a script).
            $info = @getimagesize($file['tmp_name']);
            if ($info === false || ($info['mime'] ?? '') !== $mime || $info[0] < 1 || $info[1] < 1) {
                throw new HttpException('Die Bilddatei ist beschädigt oder ungültig.', 415);
            }
        }

        // 3. Size per kind
        $max = (int) ($kind === 'image' ? $limits['max_image_bytes'] : $limits['max_video_bytes']);
        if ($size > $max) {
            $mb = intdiv($max, 1024 * 1024);
            throw new HttpException($kind === 'image'
                ? "Fotos dürfen höchstens {$mb} MB groß sein."
                : "Videos dürfen höchstens {$mb} MB groß sein.", 413);
        }

        // 4. Remove location and all other metadata before anything is stored.
        if ($kind === 'image') {
            if (!ImageSanitizer::isAvailable()) {
                // Fail closed: never store a photo that may still contain GPS data.
                error_log('BROVIAL: GD extension not loaded, photo upload refused (cannot strip EXIF).');
                throw new HttpException('Fotos können derzeit nicht verarbeitet werden. Bitte versuchen Sie es später erneut.', 503);
            }
            ImageSanitizer::sanitize($file['tmp_name'], $mime);
            if (MediaStorage::detectMime($file['tmp_name']) !== $mime) {
                throw new \RuntimeException('Re-encoded image has an unexpected type');
            }
        } else {
            VideoMetadataStripper::strip($file['tmp_name']);
        }
        clearstatcache(true, $file['tmp_name']);
        $size = (int) filesize($file['tmp_name']);

        $media = (new RequestMedia())->store(
            (int) $request['id'],
            (int) $user['id'],
            $file['tmp_name'],
            $mime === 'video/x-m4v' ? 'video/mp4' : $mime,
            $storedExtension,
            $kind,
            MediaStorage::displayName((string) $file['name'], $storedExtension),
            $size,
            (int) $limits['max_files']
        );

        jsonResponse(true, 'Datei hochgeladen.', ['media' => $media], 201);
    }

    /** GET /api/requests/{id}/media/{mediaId}: owner or admin; supports Range for video playback. */
    public function download(array $params): void
    {
        $user = Auth::user();
        $request = (new ServiceRequest())->ownerAndStatus($params['id']);

        if ($user['role'] === 'customer') {
            if ($request === null || (int) $request['customer_id'] !== (int) $user['id']) {
                throw new HttpException('Datei nicht gefunden.', 404);
            }
        } elseif ($user['role'] !== 'admin') {
            throw new HttpException('Keine Berechtigung für diese Aktion.', 403);
        } elseif ($request === null) {
            throw new HttpException('Datei nicht gefunden.', 404);
        }

        $media = (new RequestMedia())->find((int) $params['id'], $params['media_id']);
        $path = $media === null ? null : MediaStorage::absolutePath($media['file_path']);
        if ($path === null || !is_file($path)) {
            if ($media !== null) {
                error_log("BROVIAL media {$media['id']} missing on disk: {$media['file_path']}");
            }
            throw new HttpException('Datei nicht gefunden.', 404);
        }

        $extension = pathinfo($path, PATHINFO_EXTENSION);
        self::stream($path, $media['mime_type'], "brovial-{$request['request_number']}-{$media['id']}.{$extension}", $media['original_name']);
    }

    /** The single uploaded file in field "file", with PHP upload errors turned into API errors. */
    public static function uploadedFile(): array
    {
        $postMax = MediaStorage::iniBytes((string) ini_get('post_max_size'));
        $length = (int) ($_SERVER['CONTENT_LENGTH'] ?? 0);
        if ($postMax > 0 && $length > $postMax) {
            // PHP has already discarded the body.
            throw new HttpException(self::tooLargeMessage(), 413);
        }

        $contentType = strtolower((string) ($_SERVER['CONTENT_TYPE'] ?? ''));
        if (strpos($contentType, 'multipart/form-data') !== 0) {
            throw new HttpException('Bitte die Datei als multipart/form-data im Feld „file“ senden.', 415);
        }

        $file = $_FILES['file'] ?? null;
        if (!is_array($file) || !isset($file['error'])) {
            throw new HttpException('Bitte eine Datei auswählen.', 422, ['file' => 'Bitte eine Datei auswählen.']);
        }
        if (is_array($file['error'])) {
            throw new HttpException('Bitte genau eine Datei pro Upload senden.', 422, ['file' => 'Bitte genau eine Datei pro Upload senden.']);
        }

        switch ((int) $file['error']) {
            case UPLOAD_ERR_OK:
                break;
            case UPLOAD_ERR_INI_SIZE:
            case UPLOAD_ERR_FORM_SIZE:
                throw new HttpException(self::tooLargeMessage(), 413);
            case UPLOAD_ERR_PARTIAL:
                throw new HttpException('Die Datei wurde nur teilweise übertragen. Bitte erneut versuchen.', 400);
            case UPLOAD_ERR_NO_FILE:
                throw new HttpException('Bitte eine Datei auswählen.', 422, ['file' => 'Bitte eine Datei auswählen.']);
            default:
                throw new \RuntimeException('PHP upload error ' . (int) $file['error']);
        }

        if (!is_uploaded_file($file['tmp_name'])) {
            throw new HttpException('Ungültiger Upload.', 400);
        }
        return $file;
    }

    private static function tooLargeMessage(): string
    {
        $limits = Config::get('uploads');
        return sprintf(
            'Die Datei ist zu groß. Fotos dürfen höchstens %d MB, Videos höchstens %d MB groß sein.',
            intdiv((int) $limits['max_image_bytes'], 1024 * 1024),
            intdiv((int) $limits['max_video_bytes'], 1024 * 1024)
        );
    }

    /** Sends the file (or one byte range of it) and ends the request. */
    private static function stream(string $path, string $mime, string $downloadName, string $originalName): void
    {
        $size = (int) filesize($path);
        $start = 0;
        $end = $size - 1;
        $status = 200;

        $range = $_SERVER['HTTP_RANGE'] ?? null;
        if (is_string($range) && $range !== '') {
            if (!preg_match('/^bytes=(\d*)-(\d*)$/', trim($range), $m) || ($m[1] === '' && $m[2] === '')) {
                self::rangeNotSatisfiable($size);
            }
            if ($m[1] === '') {                 // "bytes=-500": last 500 bytes
                $start = max(0, $size - (int) $m[2]);
            } else {
                $start = (int) $m[1];
                $end = $m[2] === '' ? $size - 1 : min((int) $m[2], $size - 1);
            }
            if ($start > $end || $start >= $size) {
                self::rangeNotSatisfiable($size);
            }
            $status = 206;
        }

        while (ob_get_level() > 0) {
            ob_end_clean();
        }
        http_response_code($status);
        header('Content-Type: ' . $mime);
        header('Content-Length: ' . ($end - $start + 1));
        header('Accept-Ranges: bytes');
        if ($status === 206) {
            header("Content-Range: bytes {$start}-{$end}/{$size}");
        }
        header('Content-Disposition: inline; filename="' . $downloadName . '"; filename*=UTF-8\'\'' . rawurlencode($originalName));
        header('X-Content-Type-Options: nosniff');
        header("Content-Security-Policy: default-src 'none'; sandbox");
        header('Cache-Control: private, max-age=3600');

        set_time_limit(0);
        $handle = fopen($path, 'rb');
        if ($handle === false) {
            throw new \RuntimeException("Cannot open {$path}");
        }
        fseek($handle, $start);
        $remaining = $end - $start + 1;
        while ($remaining > 0 && !feof($handle)) {
            $chunk = fread($handle, (int) min(262144, $remaining));
            if ($chunk === false) {
                break;
            }
            echo $chunk;
            $remaining -= strlen($chunk);
            flush();
        }
        fclose($handle);
        exit;
    }

    private static function rangeNotSatisfiable(int $size): void
    {
        header("Content-Range: bytes */{$size}");
        throw new HttpException('Ungültiger Bereich (Range).', 416);
    }
}
