<?php

declare(strict_types=1);

namespace Brovial\Helpers;

use RuntimeException;

/**
 * Removes all metadata (EXIF incl. GPS, XMP, IPTC, comments, ICC) from an
 * uploaded photo by decoding it with GD and encoding fresh pixels.
 *
 * The EXIF orientation is applied to the pixels first, so the photo still
 * shows the right way up although the orientation tag is gone. Re-encoding
 * also destroys anything appended to or hidden in the image data.
 */
final class ImageSanitizer
{
    /** Decoding a 40 MP photo needs about 160 MB of RAM (4 bytes per pixel). */
    public const MAX_PIXELS = 40_000_000;
    private const JPEG_QUALITY = 90;
    private const WEBP_QUALITY = 90;

    public static function isAvailable(): bool
    {
        return extension_loaded('gd') && function_exists('imagewebp');
    }

    /**
     * Re-encodes $file in place.
     * @throws HttpException 413 too many pixels, 415 undecodable
     * @throws RuntimeException when GD is missing or writing fails
     */
    public static function sanitize(string $file, string $mime): void
    {
        if (!self::isAvailable()) {
            throw new RuntimeException('GD extension with WebP support is required to strip image metadata.');
        }

        $info = @getimagesize($file);
        if ($info === false || $info[0] < 1 || $info[1] < 1) {
            throw new HttpException('Die Bilddatei ist beschädigt oder ungültig.', 415);
        }
        if ($info[0] * $info[1] > self::MAX_PIXELS) {
            throw new HttpException('Das Foto hat zu viele Pixel (maximal 40 Megapixel).', 413);
        }

        $orientation = self::orientation($file, $mime);

        switch ($mime) {
            case 'image/jpeg':
                $image = @imagecreatefromjpeg($file);
                break;
            case 'image/png':
                $image = @imagecreatefrompng($file);
                break;
            case 'image/webp':
                $image = @imagecreatefromwebp($file);
                break;
            default:
                throw new HttpException('Die Bilddatei ist beschädigt oder ungültig.', 415);
        }
        if ($image === false) {
            throw new HttpException('Die Bilddatei ist beschädigt oder ungültig.', 415);
        }

        try {
            if (!imageistruecolor($image)) {
                imagepalettetotruecolor($image);
            }
            imagealphablending($image, false);
            imagesavealpha($image, true);

            $image = self::applyOrientation($image, $orientation);

            switch ($mime) {
                case 'image/jpeg':
                    $ok = imagejpeg($image, $file, self::JPEG_QUALITY);
                    break;
                case 'image/png':
                    $ok = imagepng($image, $file, 6);
                    break;
                default:
                    $ok = imagewebp($image, $file, self::WEBP_QUALITY);
            }
            if (!$ok) {
                throw new RuntimeException("Re-encoding {$mime} failed");
            }
            clearstatcache(true, $file);
        } finally {
            imagedestroy($image);
        }
    }

    /**
     * Writes a copy of an already sanitized image to $target, scaled down so the
     * longer side is at most $maxSide (smaller images are copied unchanged).
     * @return array{0:int,1:int} width and height of the written image
     */
    public static function resizedCopy(string $source, string $target, string $mime, int $maxSide): array
    {
        $info = @getimagesize($source);
        if ($info === false) {
            throw new HttpException('Die Bilddatei ist beschädigt oder ungültig.', 415);
        }
        [$width, $height] = $info;
        if (max($width, $height) <= $maxSide) {
            if (!copy($source, $target)) {
                throw new RuntimeException("Cannot write {$target}");
            }
            return [$width, $height];
        }
        $image = match ($mime) {
            'image/jpeg' => @imagecreatefromjpeg($source),
            'image/png'  => @imagecreatefrompng($source),
            'image/webp' => @imagecreatefromwebp($source),
            default      => false,
        };
        if ($image === false) {
            throw new HttpException('Die Bilddatei ist beschädigt oder ungültig.', 415);
        }
        $scale = $maxSide / max($width, $height);
        $newWidth = max(1, (int) round($width * $scale));
        $newHeight = max(1, (int) round($height * $scale));
        $scaled = imagescale($image, $newWidth, $newHeight, IMG_BICUBIC);
        imagedestroy($image);
        if ($scaled === false) {
            throw new RuntimeException('Scaling the image failed');
        }
        try {
            imagealphablending($scaled, false);
            imagesavealpha($scaled, true);
            $ok = match ($mime) {
                'image/jpeg' => imagejpeg($scaled, $target, 85),
                'image/png'  => imagepng($scaled, $target, 6),
                default      => imagewebp($scaled, $target, 85),
            };
            if (!$ok) {
                throw new RuntimeException("Writing {$target} failed");
            }
        } finally {
            imagedestroy($scaled);
        }
        return [$newWidth, $newHeight];
    }

    /**
     * EXIF orientation 1–8 (1 = as stored). JPEG via exif_read_data; for PNG
     * (eXIf chunk) and WebP (EXIF chunk) the embedded TIFF block is read.
     */
    public static function orientation(string $file, string $mime): int
    {
        if (!function_exists('exif_read_data')) {
            return 1;
        }
        if ($mime === 'image/jpeg') {
            $exif = @exif_read_data($file);
            return self::validOrientation($exif['Orientation'] ?? 1);
        }

        $bytes = (string) @file_get_contents($file);
        $tiff = $mime === 'image/png' ? self::pngExif($bytes) : self::webpExif($bytes);
        if ($tiff === null) {
            return 1;
        }
        $stream = fopen('php://memory', 'r+b');
        fwrite($stream, $tiff);
        rewind($stream);
        $exif = @exif_read_data($stream);
        fclose($stream);
        return self::validOrientation(is_array($exif) ? ($exif['Orientation'] ?? 1) : 1);
    }

    /** Rotates/flips so the pixels look like a viewer would show them. */
    private static function applyOrientation($image, int $orientation)
    {
        // imagerotate() turns counter-clockwise; 270 = 90° clockwise.
        $steps = [
            2 => [null, IMG_FLIP_HORIZONTAL],
            3 => [180, null],
            4 => [null, IMG_FLIP_VERTICAL],
            5 => [270, IMG_FLIP_HORIZONTAL], // transpose
            6 => [270, null],
            7 => [90, IMG_FLIP_HORIZONTAL],  // transverse
            8 => [90, null],
        ];
        if (!isset($steps[$orientation])) {
            return $image;
        }
        [$angle, $flip] = $steps[$orientation];
        if ($angle !== null) {
            $rotated = imagerotate($image, $angle, (int) imagecolorallocatealpha($image, 0, 0, 0, 127));
            if ($rotated === false) {
                throw new RuntimeException('imagerotate failed');
            }
            imagedestroy($image);
            $image = $rotated;
            imagealphablending($image, false);
            imagesavealpha($image, true);
        }
        if ($flip !== null) {
            imageflip($image, $flip);
        }
        return $image;
    }

    private static function validOrientation($value): int
    {
        $value = is_numeric($value) ? (int) $value : 1;
        return $value >= 1 && $value <= 8 ? $value : 1;
    }

    /** TIFF payload of a PNG eXIf chunk, if present. */
    private static function pngExif(string $bytes): ?string
    {
        $pos = 8; // after the PNG signature
        $len = strlen($bytes);
        while ($pos + 12 <= $len) {
            $size = unpack('N', substr($bytes, $pos, 4))[1];
            $type = substr($bytes, $pos + 4, 4);
            if ($type === 'eXIf') {
                return substr($bytes, $pos + 8, $size);
            }
            if ($type === 'IEND' || $size > $len) {
                break;
            }
            $pos += 12 + $size;
        }
        return null;
    }

    /** TIFF payload of a WebP EXIF chunk, if present. */
    private static function webpExif(string $bytes): ?string
    {
        $pos = 12; // after "RIFF" size "WEBP"
        $len = strlen($bytes);
        while ($pos + 8 <= $len) {
            $type = substr($bytes, $pos, 4);
            $size = unpack('V', substr($bytes, $pos + 4, 4))[1];
            if ($type === 'EXIF') {
                $payload = substr($bytes, $pos + 8, $size);
                // Some writers prefix the JPEG-style "Exif\0\0" marker.
                return strncmp($payload, "Exif\0\0", 6) === 0 ? substr($payload, 6) : $payload;
            }
            if ($size > $len) {
                break;
            }
            $pos += 8 + $size + ($size % 2);
        }
        return null;
    }
}
