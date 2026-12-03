import '../models/offer.dart';

/// Offer arithmetic exactly like the server (Backend/src/Helpers/Money.php):
/// amounts in cents, quantities and percentages in hundredths, commercial
/// rounding (half up). BigInt for the products, because on Flutter Web an
/// int is a JavaScript number and only exact up to 2^53.
abstract final class OfferMath {
  /// German VAT rate in hundredths (config.php billing.vat_rate = 19).
  static const int vatRate = 1900;

  /// "18,9" / "18.90" / "42" → 1890 / 1890 / 4200. Null for anything else
  /// (letters, more than 2 decimals, thousands separators, negative numbers).
  static int? parseHundredths(String input) {
    final text = input.trim();
    final match = RegExp(r'^(\d{1,12})(?:[.,](\d{1,2}))?$').firstMatch(text);
    if (match == null) return null;
    final whole = int.parse(match.group(1)!);
    final fraction = int.parse((match.group(2) ?? '0').padRight(2, '0'));
    return whole * 100 + fraction;
  }

  /// 1890 → "18,90"; 4250 → "42,5"; 100 → "1" (for prefilling input fields).
  static String formatInput(int hundredths, {bool keepCents = false}) {
    final whole = hundredths ~/ 100;
    final fraction = (hundredths % 100).toString().padLeft(2, '0');
    if (keepCents) return '$whole,$fraction';
    if (fraction == '00') return '$whole';
    return '$whole,${fraction.endsWith('0') ? fraction[0] : fraction}';
  }

  /// quantity (hundredths) × unit price (cents) → cents.
  static int lineTotal(int quantityHundredths, int unitPriceCents) =>
      ((BigInt.from(quantityHundredths) * BigInt.from(unitPriceCents) + BigInt.from(50)) ~/ BigInt.from(100)).toInt();

  /// cents × percent (hundredths) → cents.
  static int percentOf(int cents, int percentHundredths) =>
      ((BigInt.from(cents) * BigInt.from(percentHundredths) + BigInt.from(5000)) ~/ BigInt.from(10000)).toInt();

  /// Totals for line totals (cents) and a discount (hundredths).
  static Totals totals(Iterable<int> lineTotals, int discountPercent) {
    final subtotal = lineTotals.fold<int>(0, (a, b) => a + b);
    final discount = percentOf(subtotal, discountPercent);
    final net = subtotal - discount;
    final vat = percentOf(net, vatRate);
    return Totals(
      subtotal: subtotal,
      discountPercent: discountPercent,
      discountAmount: discount,
      net: net,
      vatRate: vatRate,
      vat: vat,
      gross: net + vat,
    );
  }
}
