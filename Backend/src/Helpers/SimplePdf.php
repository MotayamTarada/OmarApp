<?php

declare(strict_types=1);

namespace Brovial\Helpers;

/**
 * Minimal PDF 1.4 writer (no library needed): A4 pages, the standard fonts
 * Helvetica / Helvetica-Bold with WinAnsi encoding (umlauts, ß, €), text,
 * lines and filled rectangles. Coordinates are in points from the TOP-left.
 * Content streams are left uncompressed.
 */
final class SimplePdf
{
    public const WIDTH = 595.28;
    public const HEIGHT = 841.89;

    /** Helvetica glyph widths (1/1000 em) for ASCII 32–126, from the Adobe AFM. */
    private const WIDTHS = [
        278, 278, 355, 556, 556, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278, 278,
        556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 278, 278, 584, 584, 584, 556,
        1015, 667, 667, 722, 722, 667, 611, 778, 722, 278, 500, 667, 556, 833, 722, 778,
        667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 278, 278, 278, 469, 556,
        333, 556, 556, 500, 556, 556, 278, 556, 556, 222, 222, 500, 222, 833, 556, 556,
        556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500, 334, 260, 334, 584,
    ];

    /** @var string[] content stream per page */
    private array $pages = [];
    private int $current = -1;

    public function addPage(): void
    {
        $this->pages[] = '';
        $this->current = count($this->pages) - 1;
    }

    public function pageCount(): int
    {
        return count($this->pages);
    }

    /** @param array{0:float,1:float,2:float} $rgb 0–1 */
    public function text(float $x, float $y, string $text, float $size = 10, bool $bold = false, array $rgb = [0.067, 0.067, 0.067]): void
    {
        $this->pages[$this->current] .= sprintf(
            "BT /%s %.2F Tf %.3F %.3F %.3F rg %.2F %.2F Td (%s) Tj ET\n",
            $bold ? 'F2' : 'F1',
            $size,
            $rgb[0], $rgb[1], $rgb[2],
            $x,
            self::HEIGHT - $y,
            self::escape(self::winAnsi($text))
        );
    }

    /** Text ending at $right (for amounts). */
    public function textRight(float $right, float $y, string $text, float $size = 10, bool $bold = false, array $rgb = [0.067, 0.067, 0.067]): void
    {
        $this->text($right - self::width($text, $size, $bold), $y, $text, $size, $bold, $rgb);
    }

    public function line(float $x1, float $y1, float $x2, float $y2, float $width = 0.5, array $rgb = [0.85, 0.85, 0.85]): void
    {
        $this->pages[$this->current] .= sprintf(
            "%.3F %.3F %.3F RG %.2F w %.2F %.2F m %.2F %.2F l S\n",
            $rgb[0], $rgb[1], $rgb[2], $width, $x1, self::HEIGHT - $y1, $x2, self::HEIGHT - $y2
        );
    }

    public function rect(float $x, float $y, float $w, float $h, array $rgb): void
    {
        $this->pages[$this->current] .= sprintf(
            "%.3F %.3F %.3F rg %.2F %.2F %.2F %.2F re f\n",
            $rgb[0], $rgb[1], $rgb[2], $x, self::HEIGHT - $y - $h, $w, $h
        );
    }

    /** Approximate rendered width in points. */
    public static function width(string $text, float $size, bool $bold = false): float
    {
        $units = 0;
        foreach (preg_split('//u', $text, -1, PREG_SPLIT_NO_EMPTY) ?: [] as $char) {
            $code = mb_ord($char, 'UTF-8');
            $units += ($code >= 32 && $code <= 126) ? self::WIDTHS[$code - 32] : 556;
        }
        return $units * $size / 1000 * ($bold ? 1.06 : 1.0);
    }

    /** Splits text into lines no wider than $maxWidth (word wrap, keeps line breaks). */
    public static function wrap(string $text, float $maxWidth, float $size): array
    {
        $lines = [];
        foreach (preg_split('/\R/u', $text) ?: [''] as $paragraph) {
            $line = '';
            foreach (preg_split('/\s+/u', trim($paragraph), -1, PREG_SPLIT_NO_EMPTY) ?: [] as $word) {
                $candidate = $line === '' ? $word : "{$line} {$word}";
                if ($line !== '' && self::width($candidate, $size) > $maxWidth) {
                    $lines[] = $line;
                    $line = $word;
                } else {
                    $line = $candidate;
                }
            }
            $lines[] = $line;
        }
        return $lines;
    }

    public function output(): string
    {
        $objects = [];
        $objects[1] = '<< /Type /Catalog /Pages 2 0 R >>';
        $objects[3] = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>';
        $objects[4] = '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>';
        $kids = [];
        $next = 5;
        foreach ($this->pages as $content) {
            $pageId = $next++;
            $contentId = $next++;
            $kids[] = "{$pageId} 0 R";
            $objects[$pageId] = sprintf(
                '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %.2F %.2F] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents %d 0 R >>',
                self::WIDTH, self::HEIGHT, $contentId
            );
            $objects[$contentId] = '<< /Length ' . strlen($content) . " >>\nstream\n{$content}endstream";
        }
        $objects[2] = '<< /Type /Pages /Kids [' . implode(' ', $kids) . '] /Count ' . count($kids) . ' >>';
        ksort($objects);

        $pdf = "%PDF-1.4\n%\xE2\xE3\xCF\xD3\n";
        $offsets = [];
        foreach ($objects as $id => $body) {
            $offsets[$id] = strlen($pdf);
            $pdf .= "{$id} 0 obj\n{$body}\nendobj\n";
        }
        $xref = strlen($pdf);
        $pdf .= 'xref' . "\n0 " . (count($objects) + 1) . "\n0000000000 65535 f \n";
        foreach ($offsets as $offset) {
            $pdf .= sprintf("%010d 00000 n \n", $offset);
        }
        $pdf .= 'trailer' . "\n<< /Size " . (count($objects) + 1) . " /Root 1 0 R >>\nstartxref\n{$xref}\n%%EOF\n";
        return $pdf;
    }

    /** UTF-8 → Windows-1252 (WinAnsi); characters outside become "?". */
    private static function winAnsi(string $text): string
    {
        $converted = @mb_convert_encoding($text, 'Windows-1252', 'UTF-8');
        return is_string($converted) ? $converted : '?';
    }

    private static function escape(string $text): string
    {
        return strtr($text, ['\\' => '\\\\', '(' => '\\(', ')' => '\\)', "\r" => '', "\n" => ' ']);
    }
}
