import 'json_read.dart';
import 'offer.dart';

enum InvoiceStatus {
  offen('offen'),
  bezahlt('bezahlt'),
  ueberfaellig('ueberfaellig'),
  storniert('storniert'),

  /// A Stornorechnung: cancels another invoice, negative amounts.
  storno('storno'),
  entwurf('entwurf'),
  unknown('');

  const InvoiceStatus(this.apiValue);
  final String apiValue;

  static InvoiceStatus fromJson(Object? value) =>
      values.firstWhere((s) => s != unknown && s.apiValue == value, orElse: () => unknown);
}

/// Invoice from GET /invoices (list) or /invoices/{id} (with items and totals).
class Invoice {
  const Invoice({
    required this.id,
    required this.number,
    required this.requestNumber,
    required this.status,
    required this.issueDate,
    required this.dueDate,
    required this.grossCents,
    this.requestId,
    this.customerName,
    this.serviceDate,
    this.paidAt,
    this.notes,
    this.cancelReason,
    this.cancelsInvoiceId,
    this.cancelsNumber,
    this.cancelledById,
    this.cancelledByNumber,
    this.items = const [],
    this.totals,
  });

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
        id: readInt(json, 'id'),
        number: readString(json, 'invoice_number'),
        requestNumber: readString(json, 'request_number'),
        status: InvoiceStatus.fromJson(json['status']),
        issueDate: readDateOrNull(json, 'issue_date')!,
        dueDate: readDateOrNull(json, 'due_date')!,
        grossCents: readCents(json, 'gross_total'),
        requestId: json['request_id'] is int ? json['request_id'] as int : null,
        customerName: readStringOrNull(json, 'customer_name'),
        cancelReason: readStringOrNull(json, 'cancel_reason'),
        cancelsInvoiceId: json['cancels_invoice_id'] is int ? json['cancels_invoice_id'] as int : null,
        cancelsNumber: readStringOrNull(json, 'cancels_number'),
        cancelledById: json['cancelled_by_id'] is int ? json['cancelled_by_id'] as int : null,
        cancelledByNumber: readStringOrNull(json, 'cancelled_by_number'),
        serviceDate: readDateOrNull(json, 'service_date'),
        paidAt: readDateTimeOrNull(json, 'paid_at'),
        notes: readStringOrNull(json, 'notes'),
        items: json['items'] == null ? const [] : readObjectList(json, 'items').map(LineItem.fromJson).toList(),
        totals: json['subtotal'] == null ? null : Totals.fromJson(json),
      );

  final int id;
  final String number;
  final String requestNumber;
  final InvoiceStatus status;
  final DateTime issueDate;
  final DateTime dueDate;
  final int grossCents;
  final DateTime? serviceDate;
  final DateTime? paidAt;
  final String? notes;
  final int? requestId;

  /// Admin lists only.
  final String? customerName;
  final String? cancelReason;

  /// Set on a Stornorechnung: the invoice it cancels.
  final int? cancelsInvoiceId;
  final String? cancelsNumber;

  /// Set on a cancelled invoice: its Stornorechnung.
  final int? cancelledById;
  final String? cancelledByNumber;
  final List<LineItem> items;
  final Totals? totals;

  bool get isStorno => status == InvoiceStatus.storno;
  bool get canMarkPaid => status == InvoiceStatus.offen || status == InvoiceStatus.ueberfaellig;
  bool get canCancel => canMarkPaid || status == InvoiceStatus.bezahlt;
}
