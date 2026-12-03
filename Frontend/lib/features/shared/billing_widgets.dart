import 'package:flutter/material.dart';

import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../models/offer.dart';

/// Small coloured status label.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.background, required this.foreground});

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: foreground, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// "m2" → "m²", "std" → "Std." …
String lineUnitLabel(AppLocalizations l10n, String unit) => switch (unit) {
      'm2' => l10n.unitSquareMeters,
      'm' => l10n.unitMeters,
      'stueck' => l10n.unitPieces,
      'std' => l10n.unitHours,
      'pauschal' => l10n.unitFlat,
      _ => unit,
    };

/// Line items: a table on wide screens, stacked rows on phones.
class LineItemsView extends StatelessWidget {
  const LineItemsView({super.key, required this.items});

  final List<LineItem> items;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: BrovialColors.grey700);

    if (Breakpoints.isCompact(context)) {
      return Column(
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 28, child: Text('${item.position}.', style: muted)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.description, style: text.bodyMedium),
                        Text(
                          l10n.offerItemLine(
                            formatNumber(item.quantity),
                            lineUnitLabel(l10n, item.unit),
                            formatEuro(item.unitPriceCents),
                          ),
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(formatEuro(item.totalCents), style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      );
    }

    TableRow row(List<Widget> cells, {bool header = false}) => TableRow(
          decoration: header ? const BoxDecoration(color: BrovialColors.black) : null,
          children: [
            for (final cell in cells)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10), child: cell),
          ],
        );
    final headerStyle = text.labelMedium?.copyWith(color: BrovialColors.white, fontWeight: FontWeight.w700);
    return Table(
      columnWidths: const {
        0: FixedColumnWidth(48),
        1: FlexColumnWidth(),
        2: FixedColumnWidth(110),
        3: FixedColumnWidth(110),
        4: FixedColumnWidth(110),
      },
      border: const TableBorder(horizontalInside: BorderSide(color: BrovialColors.grey200)),
      children: [
        row([
          Text(l10n.offerColPos, style: headerStyle),
          Text(l10n.offerColDescription, style: headerStyle),
          Text(l10n.offerColQuantity, style: headerStyle, textAlign: TextAlign.right),
          Text(l10n.offerColUnitPrice, style: headerStyle, textAlign: TextAlign.right),
          Text(l10n.offerColTotal, style: headerStyle, textAlign: TextAlign.right),
        ], header: true),
        for (final item in items)
          row([
            Text('${item.position}'),
            Text(item.description),
            Text('${formatNumber(item.quantity)} ${lineUnitLabel(l10n, item.unit)}', textAlign: TextAlign.right),
            Text(formatEuro(item.unitPriceCents), textAlign: TextAlign.right),
            Text(formatEuro(item.totalCents), textAlign: TextAlign.right),
          ]),
      ],
    );
  }
}

/// Subtotal, discount, net, VAT and the gross total on a yellow bar.
class TotalsView extends StatelessWidget {
  const TotalsView({super.key, required this.totals});

  final Totals totals;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;

    Widget line(String label, String value, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(label, style: strong ? text.titleMedium : text.bodyMedium)),
              Text(value, style: strong ? text.titleMedium : text.bodyMedium),
            ],
          ),
        );

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          children: [
            line(l10n.totalsSubtotal, formatEuro(totals.subtotal)),
            if (totals.discountAmount != 0) ...[
              // A deduction; on a Stornorechnung (negative amounts) it is added back.
              line(
                l10n.totalsDiscount(formatPercent(totals.discountPercent)),
                totals.discountAmount > 0 ? '−${formatEuro(totals.discountAmount)}' : '+${formatEuro(-totals.discountAmount)}',
              ),
              line(l10n.totalsNet, formatEuro(totals.net)),
            ],
            line(l10n.totalsVat(formatPercent(totals.vatRate)), formatEuro(totals.vat)),
            const SizedBox(height: 6),
            Container(
              key: const ValueKey('gross-total'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: BrovialColors.yellow, borderRadius: BorderRadius.circular(10)),
              child: line(l10n.totalsGross, formatEuro(totals.gross), strong: true),
            ),
          ],
        ),
      ),
    );
  }
}
