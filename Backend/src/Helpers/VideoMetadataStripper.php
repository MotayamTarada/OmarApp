<?php

declare(strict_types=1);

namespace Brovial\Helpers;

use RuntimeException;

/**
 * Removes container metadata (incl. GPS location) from MP4 / MOV files
 * without re-encoding and without changing the file length.
 *
 * Where phones store the location:
 *   - Android / generic MP4: moov/udta/©xyz ("+52.5200+013.4050/")
 *   - iPhone / QuickTime:    moov/meta (keys + ilst, com.apple.quicktime.location.ISO6709)
 *                            and often moov/udta/©xyz as well
 *   - Adobe tools:           top-level or moov "uuid" box with XMP
 *   - Timed metadata tracks: a trak whose handler is "meta"
 *
 * Each such box is turned into a "free" box of the same size and its content
 * is overwritten with zeros. Because nothing moves, the chunk offsets in
 * stco/co64 stay valid and the video plays exactly as before.
 *
 * Not covered: samples of a timed metadata track live in "mdat" next to the
 * video/audio data. The track is removed from the index (players and tools
 * no longer see it), but its sample bytes are not overwritten.
 */
final class VideoMetadataStripper
{
    /** Adobe XMP uuid box id. */
    private const XMP_UUID = "\xBE\x7A\xCF\xCB\x97\xA9\x42\xE8\x9C\x71\x99\x94\x91\xE3\xAF\xAC";
    private const MAX_DEPTH = 8;

    /** @return int number of boxes neutralised */
    public static function strip(string $file): int
    {
        $handle = @fopen($file, 'r+b');
        if ($handle === false) {
            throw new RuntimeException("Cannot open {$file}");
        }
        try {
            $size = (int) fstat($handle)['size'];
            $count = 0;
            self::walk($handle, 0, $size, 'root', 0, $count);
            fflush($handle);
            return $count;
        } finally {
            fclose($handle);
        }
    }

    /** @param resource $h */
    private static function walk($h, int $start, int $end, string $parent, int $depth, int &$count): void
    {
        if ($depth > self::MAX_DEPTH) {
            return;
        }
        $pos = $start;
        while ($pos + 8 <= $end) {
            $box = self::readHeader($h, $pos, $end);
            if ($box === null) {
                return; // malformed: leave the rest untouched
            }
            [$type, $size, $headerSize] = $box;
            $bodyStart = $pos + $headerSize;
            $boxEnd = $pos + $size;

            if ($type === 'uuid' && self::isXmpUuid($h, $bodyStart, $boxEnd)) {
                self::neutralise($h, $pos, $headerSize, $size, $count);
            } elseif ($parent === 'root' && $type === 'meta') {
                self::neutralise($h, $pos, $headerSize, $size, $count);
            } elseif ($parent === 'root' && $type === 'moov') {
                self::walk($h, $bodyStart, $boxEnd, 'moov', $depth + 1, $count);
            } elseif (($parent === 'moov' || $parent === 'trak') && ($type === 'udta' || $type === 'meta')) {
                self::neutralise($h, $pos, $headerSize, $size, $count);
            } elseif ($parent === 'moov' && $type === 'trak') {
                if (self::handlerType($h, $bodyStart, $boxEnd, $depth + 1) === 'meta') {
                    self::neutralise($h, $pos, $headerSize, $size, $count);
                } else {
                    self::walk($h, $bodyStart, $boxEnd, 'trak', $depth + 1, $count);
                }
            }
            $pos = $boxEnd;
        }
    }

    /**
     * @param resource $h
     * @return array{0:string,1:int,2:int}|null [type, total size, header size]
     */
    private static function readHeader($h, int $pos, int $end): ?array
    {
        fseek($h, $pos);
        $raw = fread($h, 8);
        if ($raw === false || strlen($raw) < 8) {
            return null;
        }
        $size = unpack('N', substr($raw, 0, 4))[1];
        $type = substr($raw, 4, 4);
        $header = 8;
        if ($size === 1) {                       // 64-bit size follows
            $large = fread($h, 8);
            if ($large === false || strlen($large) < 8) {
                return null;
            }
            $size = unpack('J', $large)[1];
            $header = 16;
        } elseif ($size === 0) {                 // box runs to the end
            $size = $end - $pos;
        }
        if ($size < $header || $pos + $size > $end) {
            return null;
        }
        return [$type, $size, $header];
    }

    /** Handler type of a trak (trak/mdia/hdlr), e.g. "vide", "soun", "meta". */
    private static function handlerType($h, int $start, int $end, int $depth): ?string
    {
        $pos = $start;
        while ($pos + 8 <= $end) {
            $box = self::readHeader($h, $pos, $end);
            if ($box === null) {
                return null;
            }
            [$type, $size, $header] = $box;
            if ($type === 'mdia' && $depth <= self::MAX_DEPTH) {
                return self::handlerType($h, $pos + $header, $pos + $size, $depth + 1);
            }
            if ($type === 'hdlr' && $size >= $header + 12) {
                fseek($h, $pos + $header + 8); // version/flags (4) + pre_defined (4)
                $handler = fread($h, 4);
                return is_string($handler) ? $handler : null;
            }
            $pos += $size;
        }
        return null;
    }

    private static function isXmpUuid($h, int $bodyStart, int $boxEnd): bool
    {
        if ($bodyStart + 16 > $boxEnd) {
            return false;
        }
        fseek($h, $bodyStart);
        return fread($h, 16) === self::XMP_UUID;
    }

    /** Renames the box to "free" and zero-fills its content. */
    private static function neutralise($h, int $pos, int $headerSize, int $size, int &$count): void
    {
        fseek($h, $pos + 4);
        fwrite($h, 'free');
        $remaining = $size - $headerSize;
        fseek($h, $pos + $headerSize);
        $zeros = str_repeat("\0", 65536);
        while ($remaining > 0) {
            $n = min($remaining, 65536);
            fwrite($h, $n === 65536 ? $zeros : substr($zeros, 0, $n));
            $remaining -= $n;
        }
        $count++;
    }
}
