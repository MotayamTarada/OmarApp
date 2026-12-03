<?php

declare(strict_types=1);

namespace Brovial\Helpers;

use finfo;
use RuntimeException;

/**
 * File storage for request photos and videos.
 *
 * - Files live under config uploads.path (outside the web root by default).
 * - Stored names are random: r<requestId>/<32 hex>.<ext>; the original name is
 *   only kept as text in the database, never used for the file system.
 * - The type is decided by the file content (finfo), not by the name or the
 *   Content-Type the client sent.
 */
final class MediaStorage
{
    /** Detected MIME type => [stored extension, media_type]. Nothing else is accepted. */
    public const TYPES = [
        'image/jpeg'      => ['jpg', 'image'],
        'image/png'       => ['png', 'image'],
        'image/webp'      => ['webp', 'image'],
        'video/mp4'       => ['mp4', 'video'],
        'video/x-m4v'     => ['mp4', 'video'], // some encoders label MP4 this way
        'video/quicktime' => ['mov', 'video'],
    ];

    /** File name extensions accepted from the client (still checked against the content). */
    public const EXTENSIONS = [
        'jpg' => 'image', 'jpeg' => 'image', 'png' => 'image', 'webp' => 'image',
        'mp4' => 'video', 'mov' => 'video',
    ];

    private const RELATIVE_PATTERN = '#^r[1-9][0-9]{0,9}/[a-f0-9]{32}\.(jpg|png|webp|mp4|mov)$#';

    /** Portfolio photos: portfolio/p<projectId>/<32 hex>.<ext>, preview with "_t". */
    private const PORTFOLIO_PATTERN = '#^portfolio/p[1-9][0-9]{0,9}/[a-f0-9]{32}(?:_t)?\.(jpg|png|webp)$#';

    /** @return array{0:string,1:string} new random relative paths [photo, preview] of a project photo */
    public static function newPortfolioPaths(int $projectId, string $extension): array
    {
        $name = sprintf('portfolio/p%d/%s', $projectId, bin2hex(random_bytes(16)));
        return ["{$name}.{$extension}", "{$name}_t.{$extension}"];
    }

    /** Absolute path of a portfolio file; only paths made by newPortfolioPaths() are accepted. */
    public static function portfolioAbsolutePath(string $relative): string
    {
        if (!preg_match(self::PORTFOLIO_PATTERN, $relative)) {
            throw new RuntimeException('Invalid portfolio path');
        }
        return self::root() . DIRECTORY_SEPARATOR . str_replace('/', DIRECTORY_SEPARATOR, $relative);
    }

    /**
     * Real MIME type from the file content. An unreadable file (e.g. locked or
     * removed by a virus scanner right after upload) counts as unknown.
     */
    public static function detectMime(string $file): string
    {
        $mime = @(new finfo(FILEINFO_MIME_TYPE))->file($file);
        return is_string($mime) && $mime !== '' ? strtolower($mime) : 'application/octet-stream';
    }

    /** New random relative path for a file of a request. */
    public static function newRelativePath(int $requestId, string $extension): string
    {
        return sprintf('r%d/%s.%s', $requestId, bin2hex(random_bytes(16)), $extension);
    }

    /**
     * Absolute path for a stored relative path. Only paths in the exact format
     * produced by newRelativePath() are accepted, so "../" can never escape.
     */
    public static function absolutePath(string $relative): string
    {
        if (!preg_match(self::RELATIVE_PATTERN, $relative)) {
            throw new RuntimeException('Invalid media path');
        }
        return self::root() . DIRECTORY_SEPARATOR . str_replace('/', DIRECTORY_SEPARATOR, $relative);
    }

    /** Creates the folder for a file if needed. */
    public static function ensureDirectory(string $absoluteFile): void
    {
        $dir = dirname($absoluteFile);
        if (!is_dir($dir) && !mkdir($dir, 0750, true) && !is_dir($dir)) {
            throw new RuntimeException("Cannot create upload directory {$dir}");
        }
    }

    /** Storage root; created on first use together with a protective .htaccess. */
    public static function root(): string
    {
        $root = rtrim((string) Config::get('uploads.path'), '/\\');
        if (!is_dir($root) && !mkdir($root, 0750, true) && !is_dir($root)) {
            throw new RuntimeException("Cannot create upload directory {$root}");
        }
        $htaccess = $root . DIRECTORY_SEPARATOR . '.htaccess';
        if (!is_file($htaccess)) {
            // Defense in depth, in case uploads.path is ever moved into the web root.
            file_put_contents($htaccess, implode("\n", [
                '# BROVIAL uploads: never served directly, never executed.',
                'Require all denied',
                'Options -Indexes -ExecCGI',
                'RemoveHandler .php .phtml .phar .php5 .php7 .php8 .pht',
                'RemoveType .php .phtml .phar .php5 .php7 .php8 .pht',
                '<IfModule mod_php.c>',
                '    php_flag engine off',
                '</IfModule>',
                '<IfModule mod_php7.c>',
                '    php_flag engine off',
                '</IfModule>',
                '',
            ]));
        }
        return $root;
    }

    /** Original file name made safe for display: no path, no control characters, ≤ 200 chars. */
    public static function displayName(string $name, string $extension): string
    {
        $name = basename(str_replace('\\', '/', $name));
        $name = preg_replace('/[\x00-\x1F\x7F]/u', '', $name) ?? '';
        $name = trim($name, " .\t");
        if ($name === '' || !mb_check_encoding($name, 'UTF-8')) {
            return "datei.{$extension}";
        }
        return mb_substr($name, 0, 200, 'UTF-8');
    }

    /** "100M" → 104857600 (php.ini shorthand). */
    public static function iniBytes(string $value): int
    {
        $value = trim($value);
        if ($value === '') {
            return 0;
        }
        $number = (int) $value;
        switch (strtolower(substr($value, -1))) {
            case 'g':
                return $number * 1024 * 1024 * 1024;
            case 'm':
                return $number * 1024 * 1024;
            case 'k':
                return $number * 1024;
            default:
                return $number;
        }
    }
}
