<?php

declare(strict_types=1);

namespace Brovial\Helpers;

/**
 * Money and quantities as integers (cents / hundredths) so sums never suffer
 * from floating point errors. Rounding is commercial (half up).
 */
final class Money
{
    /**
     * JSON number with at most 2 decimals → hundredths (24.5 → 2450).
     * Returns null when the value is not a number or has more decimals.
     * @param mixed $value
     */
    public static function hundredths($value): ?int
    {
        if (is_int($value)) {
            return $value * 100;
        }
        if (!is_float($value) || !is_finite($value)) {
            return null;
        }
        $scaled = $value * 100;
        $rounded = round($scaled);
        if (abs($scaled - $rounded) > 1e-6) {
            return null; // more than 2 decimals
        }
        return (int) $rounded;
    }

    /** quantity (hundredths) × unit price (cents) → line total in cents. */
    public static function lineTotal(int $quantityHundredths, int $unitPriceCents): int
    {
        return intdiv($quantityHundredths * $unitPriceCents + 50, 100);
    }

    /** cents × percent (hundredths, 1900 = 19 %) → cents, rounded. */
    public static function percentOf(int $cents, int $percentHundredths): int
    {
        return intdiv($cents * $percentHundredths + 5000, 10000);
    }

    /** 123450 → "1234.50" (DECIMAL column / API format). */
    public static function decimal(int $cents): string
    {
        $sign = $cents < 0 ? '-' : '';
        $cents = abs($cents);
        return sprintf('%s%d.%02d', $sign, intdiv($cents, 100), $cents % 100);
    }

    /** "1234.50" (from a DECIMAL column) → 123450. */
    public static function fromDecimal(string $value): int
    {
        $negative = strpos($value, '-') === 0;
        [$whole, $fraction] = array_pad(explode('.', ltrim($value, '-'), 2), 2, '0');
        $cents = (int) $whole * 100 + (int) str_pad(substr($fraction, 0, 2), 2, '0');
        return $negative ? -$cents : $cents;
    }

    /** 123450 → "1.234,50 €" (German display, e.g. in PDFs). */
    public static function format(int $cents): string
    {
        return number_format($cents / 100, 2, ',', '.') . ' €';
    }
}
