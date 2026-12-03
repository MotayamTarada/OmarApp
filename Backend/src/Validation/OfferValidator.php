<?php

declare(strict_types=1);

namespace Brovial\Validation;

use Brovial\Helpers\Config;
use Brovial\Helpers\HttpException;
use Brovial\Helpers\Money;
use Brovial\Helpers\Validator;

/**
 * Body of POST /api/admin/requests/{id}/offer and PUT /api/admin/offers/{id}:
 *
 *   { "items": [ { "description": "Spachteln Q3", "quantity": 42.5, "unit": "m2",
 *                  "unit_price": 18.9, "item_type": "leistung", "service_id": 5 } ],
 *     "discount_percent": 5, "valid_until": "2026-12-31", "notes": "…" }
 *
 * All amounts are computed here in cents; the client never sends totals.
 * Error keys: "items", "items.<i>.<field>", "discount_percent", "valid_until", "notes", "total".
 */
final class OfferValidator
{
    public const UNITS = ['m2', 'm', 'stueck', 'std', 'pauschal'];
    public const ITEM_TYPES = ['leistung', 'material', 'sonstiges'];
    private const MAX_ITEMS = 100;
    private const MAX_QUANTITY = 99999999;    // hundredths: 999 999.99
    private const MAX_UNIT_PRICE = 999999999; // cents: 9 999 999.99
    private const MAX_TOTAL = 999999999999;   // cents: DECIMAL(12,2)

    /**
     * @param int[] $requestServiceIds services of the request (item service_id must be one of them)
     * @return array{items:list<array<string,mixed>>,discount_percent:int,valid_until:string,notes:?string,
     *               subtotal:int,discount_amount:int,net_total:int,vat_rate:int,vat_amount:int,gross_total:int}
     *         money in cents, percentages in hundredths
     */
    public static function validate(array $input, array $requestServiceIds): array
    {
        $v = (new Validator($input))
            ->text('notes', false, 5000)
            ->date('valid_until', false, true);

        $items = [];
        $raw = $input['items'] ?? null;
        if (!is_array($raw) || $raw === [] || array_keys($raw) !== range(0, count($raw) - 1)) {
            $v->addError('items', 'Bitte mindestens eine Position angeben.');
        } elseif (count($raw) > self::MAX_ITEMS) {
            $v->addError('items', 'Höchstens ' . self::MAX_ITEMS . ' Positionen pro Angebot.');
        } else {
            foreach ($raw as $i => $item) {
                $key = "items.{$i}";
                if (!is_array($item)) {
                    $v->addError($key, 'Ungültige Position.');
                    continue;
                }
                $description = is_string($item['description'] ?? null) ? trim($item['description']) : '';
                if ($description === '' || mb_strlen($description) > 500 || preg_match('/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/', $description)) {
                    $v->addError("{$key}.description", 'Bitte eine Beschreibung (höchstens 500 Zeichen) angeben.');
                }
                $quantity = Money::hundredths($item['quantity'] ?? null);
                if ($quantity === null || $quantity <= 0 || $quantity > self::MAX_QUANTITY) {
                    $v->addError("{$key}.quantity", 'Bitte eine Menge größer 0 mit höchstens 2 Nachkommastellen angeben.');
                }
                $price = Money::hundredths($item['unit_price'] ?? null);
                if ($price === null || $price < 0 || $price > self::MAX_UNIT_PRICE) {
                    $v->addError("{$key}.unit_price", 'Bitte einen Einzelpreis ab 0,00 € mit höchstens 2 Nachkommastellen angeben.');
                }
                $unit = $item['unit'] ?? 'stueck';
                if (!in_array($unit, self::UNITS, true)) {
                    $v->addError("{$key}.unit", 'Ungültige Einheit.');
                }
                $type = $item['item_type'] ?? 'leistung';
                if (!in_array($type, self::ITEM_TYPES, true)) {
                    $v->addError("{$key}.item_type", 'Ungültige Positionsart.');
                }
                $serviceId = $item['service_id'] ?? null;
                if ($serviceId !== null && (!is_int($serviceId) || !in_array($serviceId, $requestServiceIds, true))) {
                    $v->addError("{$key}.service_id", 'Diese Leistung gehört nicht zur Anfrage.');
                }
                if ($quantity !== null && $price !== null && $description !== '') {
                    $items[] = [
                        'position'    => $i + 1,
                        'item_type'   => $type,
                        'service_id'  => $serviceId,
                        'description' => $description,
                        'quantity'    => $quantity,
                        'unit'        => $unit,
                        'unit_price'  => $price,
                        'total'       => Money::lineTotal($quantity, $price),
                    ];
                }
            }
        }

        $discount = 0;
        if (array_key_exists('discount_percent', $input) && $input['discount_percent'] !== null) {
            $discount = Money::hundredths($input['discount_percent']);
            if ($discount === null || $discount < 0 || $discount > 10000) {
                $v->addError('discount_percent', 'Der Rabatt muss zwischen 0 und 100 % liegen.');
                $discount = 0;
            }
        }

        $clean = $v->validate();

        $vatRate = (int) Config::get('billing.vat_rate') * 100;
        $subtotal = array_sum(array_column($items, 'total'));
        // Check before the percentage maths: subtotal × 1900 would overflow 64-bit ints.
        if ($subtotal > self::MAX_TOTAL) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['total' => 'Die Angebotssumme ist zu groß.']);
        }
        $discountAmount = Money::percentOf($subtotal, $discount);
        $net = $subtotal - $discountAmount;
        $vat = Money::percentOf($net, $vatRate);
        $gross = $net + $vat;
        if ($gross > self::MAX_TOTAL) {
            throw new HttpException('Bitte überprüfen Sie Ihre Eingaben.', 422, ['total' => 'Die Angebotssumme ist zu groß.']);
        }

        return [
            'items'            => $items,
            'discount_percent' => $discount,
            'valid_until'      => $clean['valid_until'] ?? date('Y-m-d', strtotime('+' . (int) Config::get('billing.offer_valid_days') . ' days')),
            'notes'            => $clean['notes'],
            'subtotal'         => $subtotal,
            'discount_amount'  => $discountAmount,
            'net_total'        => $net,
            'vat_rate'         => $vatRate,
            'vat_amount'       => $vat,
            'gross_total'      => $gross,
        ];
    }
}
