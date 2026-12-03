import 'json_read.dart';

enum OfferStatus {
  entwurf('entwurf'),
  gesendet('gesendet'),
  angenommen('angenommen'),
  abgelehnt('abgelehnt'),
  abgelaufen('abgelaufen'),
  unknown('');

  const OfferStatus(this.apiValue);
  final String apiValue;

  static OfferStatus fromJson(Object? value) =>
      values.firstWhere((s) => s != unknown && s.apiValue == value, orElse: () => unknown);
}

/// A line of an offer or invoice. Money in cents, quantity as number.
class LineItem {
  const LineItem({
    required this.position,
    required this.itemType,
    required this.description,
    required this.quantity,
    required this.unit,
    required this.unitPriceCents,
    required this.totalCents,
  });

  factory LineItem.fromJson(Map<String, dynamic> json) => LineItem(
        position: readInt(json, 'position'),
        itemType: readStringOrNull(json, 'item_type') ?? 'leistung',
        description: readString(json, 'description'),
        quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
        unit: readString(json, 'unit'),
        unitPriceCents: readCents(json, 'unit_price'),
        totalCents: readCents(json, 'total'),
      );

  final int position;

  /// leistung | material | sonstiges
  final String itemType;
  final String description;
  final double quantity;

  /// m2 | m | stueck | std | pauschal
  final String unit;
  final int unitPriceCents;
  final int totalCents;
}

/// Amounts shared by offers and invoices (cents; percentages in hundredths).
class Totals {
  const Totals({
    required this.subtotal,
    required this.discountPercent,
    required this.discountAmount,
    required this.net,
    required this.vatRate,
    required this.vat,
    required this.gross,
  });

  factory Totals.fromJson(Map<String, dynamic> json) => Totals(
        subtotal: readCents(json, 'subtotal'),
        discountPercent: json['discount_percent'] == null ? 0 : readCents(json, 'discount_percent'),
        discountAmount: readCents(json, 'discount_amount'),
        net: readCents(json, 'net_total'),
        vatRate: readCents(json, 'vat_rate'),
        vat: readCents(json, 'vat_amount'),
        gross: readCents(json, 'gross_total'),
      );

  final int subtotal;
  final int discountPercent;
  final int discountAmount;
  final int net;
  final int vatRate;
  final int vat;
  final int gross;
}

/// Offer from GET /offers (list) or /offers/{id} (with items and totals).
class Offer {
  const Offer({
    required this.id,
    required this.number,
    required this.requestId,
    required this.requestNumber,
    required this.requestTitle,
    required this.status,
    required this.grossCents,
    this.validUntil,
    this.sentAt,
    this.respondedAt,
    this.notes,
    this.items = const [],
    this.totals,
  });

  factory Offer.fromJson(Map<String, dynamic> json) => Offer(
        id: readInt(json, 'id'),
        number: readString(json, 'offer_number'),
        requestId: readInt(json, 'request_id'),
        requestNumber: readString(json, 'request_number'),
        requestTitle: readString(json, 'request_title'),
        status: OfferStatus.fromJson(json['status']),
        grossCents: readCents(json, 'gross_total'),
        validUntil: readDateOrNull(json, 'valid_until'),
        sentAt: readDateTimeOrNull(json, 'sent_at'),
        respondedAt: readDateTimeOrNull(json, 'responded_at'),
        notes: readStringOrNull(json, 'notes'),
        items: json['items'] == null ? const [] : readObjectList(json, 'items').map(LineItem.fromJson).toList(),
        totals: json['subtotal'] == null ? null : Totals.fromJson(json),
      );

  final int id;
  final String number;
  final int requestId;
  final String requestNumber;
  final String requestTitle;
  final OfferStatus status;
  final int grossCents;
  final DateTime? validUntil;
  final DateTime? sentAt;
  final DateTime? respondedAt;
  final String? notes;
  final List<LineItem> items;
  final Totals? totals;

  bool get canRespond => status == OfferStatus.gesendet;
}
