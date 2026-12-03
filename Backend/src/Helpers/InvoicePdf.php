<?php

declare(strict_types=1);

namespace Brovial\Helpers;

/**
 * Renders an invoice as PDF with the details § 14 UStG asks for: seller and
 * customer name/address, seller VAT ID, invoice date and sequential number,
 * service date, description and quantity of the services, net amounts, VAT
 * rate and amount, gross total.
 *
 * A Stornorechnung (status "storno") uses the same layout with the title
 * "Stornorechnung", the number and date of the cancelled invoice, negative
 * amounts and, instead of payment terms, a refund or "nicht mehr zahlen" note.
 */
final class InvoicePdf
{
    private const BLACK = [0.067, 0.067, 0.067];
    private const YELLOW = [1.0, 0.769, 0.0];
    private const GREY = [0.36, 0.36, 0.33];
    private const LEFT = 56.0;
    private const RIGHT = 539.0;
    private const BOTTOM_LIMIT = 700.0;  // below this the footer starts
    private const UNITS = ['m2' => 'm²', 'm' => 'm', 'stueck' => 'Stück', 'std' => 'Std.', 'pauschal' => 'pauschal'];

    /**
     * @param array $invoice  invoice with items (money as DECIMAL strings)
     * @param array $customer first_name, last_name, company, street, zip, city
     */
    public static function render(array $invoice, array $customer, array $company): string
    {
        $storno = ($invoice['status'] ?? '') === 'storno';
        $pdf = new SimplePdf();
        $pdf->addPage();
        $y = self::header($pdf, $company);

        // Addresses
        $pdf->text(self::LEFT, 150, "{$company['name']} · {$company['street']} · {$company['zip']} {$company['city']}", 7, false, self::GREY);
        $addressLines = array_values(array_filter([
            $customer['company'] ?? null,
            trim(($customer['first_name'] ?? '') . ' ' . ($customer['last_name'] ?? '')),
            $customer['street'] ?? null,
            trim(($customer['zip'] ?? '') . ' ' . ($customer['city'] ?? '')),
        ], static fn($l) => is_string($l) && trim($l) !== ''));
        foreach ($addressLines as $i => $line) {
            $pdf->text(self::LEFT, 168 + $i * 14, $line, 10);
        }

        $meta = [
            'Rechnungsnummer' => $invoice['invoice_number'],
            'Rechnungsdatum'  => self::date($invoice['issue_date']),
            'Leistungsdatum'  => self::date($invoice['service_date'] ?? $invoice['issue_date']),
            'Anfrage'         => $invoice['request_number'],
            'Kundennummer'    => (string) $invoice['customer_id'],
        ];
        if ($storno) {
            $meta = ['Stornorechnung' => $invoice['invoice_number'], 'Storno zu Rechnung' => (string) $invoice['cancels_number']]
                + array_slice($meta, 1, null, true);
        }
        $my = 168;
        foreach ($meta as $label => $value) {
            $pdf->text(360, $my, $label, 9, false, self::GREY);
            $pdf->textRight(self::RIGHT, $my, $value, 9, true);
            $my += 14;
        }

        $y = 270;
        $pdf->text(self::LEFT, $y, ($storno ? 'Stornorechnung ' : 'Rechnung ') . $invoice['invoice_number'], 16, true);
        $y += 22;
        if ($storno) {
            $intro = sprintf(
                'Hiermit stornieren wir die Rechnung %s vom %s vollständig. Alle Positionen werden mit negativen Beträgen aufgehoben.',
                $invoice['cancels_number'],
                self::date((string) $invoice['cancels_issue_date'])
            );
            foreach (SimplePdf::wrap($intro, self::RIGHT - self::LEFT, 10) as $line) {
                $pdf->text(self::LEFT, $y, $line, 10);
                $y += 13;
            }
            if (!empty($invoice['cancel_reason'])) {
                foreach (SimplePdf::wrap('Grund: ' . $invoice['cancel_reason'], self::RIGHT - self::LEFT, 10) as $line) {
                    $pdf->text(self::LEFT, $y, $line, 10);
                    $y += 13;
                }
            }
            $y += 13;
        } else {
            $pdf->text(self::LEFT, $y, 'Vielen Dank für Ihren Auftrag. Wir berechnen folgende Leistungen:', 10);
            $y += 26;
        }

        // Items
        $y = self::tableHeader($pdf, $y);
        foreach ($invoice['items'] as $item) {
            $lines = SimplePdf::wrap($item['description'], 215, 9);
            $rowHeight = max(1, count($lines)) * 12 + 6;
            if ($y + $rowHeight > self::BOTTOM_LIMIT) {
                self::footer($pdf, $company);
                $pdf->addPage();
                $y = self::tableHeader($pdf, self::header($pdf, $company) + 20);
            }
            $pdf->text(self::LEFT, $y, (string) $item['position'], 9);
            foreach ($lines as $i => $line) {
                $pdf->text(self::LEFT + 28, $y + $i * 12, $line, 9);
            }
            $pdf->textRight(355, $y, self::number((float) $item['quantity']), 9);
            $pdf->text(362, $y, self::UNITS[$item['unit']] ?? $item['unit'], 9);
            $pdf->textRight(465, $y, Money::format(Money::fromDecimal($item['unit_price'])), 9);
            $pdf->textRight(self::RIGHT, $y, Money::format(Money::fromDecimal($item['total'])), 9);
            $y += $rowHeight;
            $pdf->line(self::LEFT, $y - 9, self::RIGHT, $y - 9);
        }

        // Totals
        if ($y + 120 > self::BOTTOM_LIMIT) {
            self::footer($pdf, $company);
            $pdf->addPage();
            $y = self::header($pdf, $company) + 20;
        }
        $y += 8;
        $rows = [['Zwischensumme (netto)', $invoice['subtotal'], false]];
        if (Money::fromDecimal($invoice['discount_amount']) !== 0) {
            // Shown as deduction: −46,16 € on the invoice, +46,16 € on its storno.
            $rows[] = ['Rabatt ' . self::number((float) $invoice['discount_percent']) . ' %', Money::decimal(-Money::fromDecimal($invoice['discount_amount'])), false];
            $rows[] = ['Nettobetrag', $invoice['net_total'], false];
        }
        $rows[] = ['Umsatzsteuer ' . self::number((float) $invoice['vat_rate']) . ' %', $invoice['vat_amount'], false];
        foreach ($rows as [$label, $amount, $bold]) {
            $pdf->text(330, $y, $label, 10, $bold);
            $pdf->textRight(self::RIGHT, $y, Money::format(Money::fromDecimal($amount)), 10, $bold);
            $y += 16;
        }
        $pdf->rect(320, $y - 11, self::RIGHT - 320 + 8, 22, self::YELLOW);
        $pdf->text(330, $y + 4, 'Gesamtbetrag', 11, true);
        $pdf->textRight(self::RIGHT, $y + 4, Money::format(Money::fromDecimal($invoice['gross_total'])), 11, true);
        $y += 40;

        // Payment terms and notes
        if ($storno && !empty($invoice['cancels_paid_at'])) {
            $payment = sprintf(
                'Den bereits gezahlten Betrag von %s erstatten wir Ihnen auf das Konto, von dem Sie gezahlt haben.',
                Money::format(-Money::fromDecimal($invoice['gross_total']))
            );
        } elseif ($storno) {
            $payment = sprintf('Die Rechnung %s ist damit aufgehoben. Bitte zahlen Sie diese Rechnung nicht mehr.', $invoice['cancels_number']);
        } else {
            $payment = sprintf(
                'Bitte überweisen Sie den Gesamtbetrag bis zum %s unter Angabe der Rechnungsnummer %s auf das unten genannte Konto.',
                self::date($invoice['due_date']),
                $invoice['invoice_number']
            );
        }
        foreach (array_merge(SimplePdf::wrap($payment, self::RIGHT - self::LEFT, 9), $invoice['notes'] ? array_merge([''], SimplePdf::wrap($invoice['notes'], self::RIGHT - self::LEFT, 9)) : []) as $line) {
            if ($y > self::BOTTOM_LIMIT) {
                self::footer($pdf, $company);
                $pdf->addPage();
                $y = self::header($pdf, $company) + 20;
            }
            $pdf->text(self::LEFT, $y, $line, 9);
            $y += 13;
        }

        self::footer($pdf, $company);
        return $pdf->output();
    }

    private static function header(SimplePdf $pdf, array $company): float
    {
        $pdf->rect(0, 0, SimplePdf::WIDTH, 8, self::YELLOW);
        $pdf->rect(self::LEFT, 44, 20, 20, self::YELLOW);
        $pdf->text(self::LEFT + 5.5, 59, 'B', 14, true);
        $pdf->text(self::LEFT + 30, 60, 'BROVIAL', 20, true);
        $pdf->text(self::LEFT + 30, 74, 'Alle Gewerke. Eine App.', 8, false, self::GREY);
        $pdf->textRight(self::RIGHT, 52, $company['name'], 9, true);
        $pdf->textRight(self::RIGHT, 64, "{$company['street']}, {$company['zip']} {$company['city']}", 8, false, self::GREY);
        $pdf->textRight(self::RIGHT, 75, "{$company['phone']} · {$company['email']}", 8, false, self::GREY);
        return 100;
    }

    private static function tableHeader(SimplePdf $pdf, float $y): float
    {
        $pdf->rect(self::LEFT - 6, $y - 12, self::RIGHT - self::LEFT + 12, 18, self::BLACK);
        $white = [1, 1, 1];
        $pdf->text(self::LEFT, $y, 'Pos.', 8, true, $white);
        $pdf->text(self::LEFT + 28, $y, 'Beschreibung', 8, true, $white);
        $pdf->textRight(355, $y, 'Menge', 8, true, $white);
        $pdf->text(362, $y, 'Einheit', 8, true, $white);
        $pdf->textRight(465, $y, 'Einzelpreis', 8, true, $white);
        $pdf->textRight(self::RIGHT, $y, 'Gesamt', 8, true, $white);
        return $y + 22;
    }

    private static function footer(SimplePdf $pdf, array $company): void
    {
        $y = 770;
        $pdf->line(self::LEFT, $y - 12, self::RIGHT, $y - 12);
        $columns = [
            [$company['name'], "{$company['street']}", "{$company['zip']} {$company['city']}"],
            ["Geschäftsführung: {$company['manager']}", $company['register'], "USt-IdNr.: {$company['vat_id']}"],
            [$company['bank'], "IBAN: {$company['iban']}", "BIC: {$company['bic']}"],
        ];
        foreach ($columns as $c => $lines) {
            foreach ($lines as $i => $line) {
                $pdf->text(self::LEFT + $c * 165, $y + $i * 10, $line, 7, false, self::GREY);
            }
        }
        $pdf->textRight(self::RIGHT, $y + 34, 'Seite ' . $pdf->pageCount(), 7, false, self::GREY);
    }

    private static function date(string $ymd): string
    {
        return date('d.m.Y', strtotime($ymd));
    }

    private static function number(float $n): string
    {
        $s = number_format($n, 2, ',', '.');
        return rtrim(rtrim($s, '0'), ',');
    }
}
