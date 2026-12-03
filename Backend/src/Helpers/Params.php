<?php

declare(strict_types=1);

namespace Brovial\Helpers;

/** Validated query-string parameters. */
final class Params
{
    /** Positive integer ?name=…, or $default. @throws HttpException 422 */
    public static function positiveInt(string $name, int $default, int $max): int
    {
        $raw = $_GET[$name] ?? null;
        if ($raw === null || $raw === '') {
            return $default;
        }
        if (!is_string($raw) || !ctype_digit($raw) || strlen($raw) > 9 || (int) $raw < 1 || (int) $raw > $max) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, [
                $name => "Bitte eine ganze Zahl zwischen 1 und {$max} angeben.",
            ]);
        }
        return (int) $raw;
    }

    /** ?name=… that must be one of $allowed, or null. @throws HttpException 422 */
    public static function oneOf(string $name, array $allowed): ?string
    {
        $raw = $_GET[$name] ?? null;
        if ($raw === null || $raw === '') {
            return null;
        }
        if (!is_string($raw) || !in_array($raw, $allowed, true)) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, [
                $name => 'Erlaubt: ' . implode(', ', $allowed) . '.',
            ]);
        }
        return $raw;
    }

    /** ?name=YYYY-MM-DD, or null. @throws HttpException 422 */
    public static function date(string $name): ?string
    {
        $raw = $_GET[$name] ?? null;
        if ($raw === null || $raw === '') {
            return null;
        }
        $date = is_string($raw) ? Validator::parseDate($raw) : null;
        if ($date === null) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, [$name => 'Bitte ein Datum im Format JJJJ-MM-TT angeben.']);
        }
        return $date;
    }
}
