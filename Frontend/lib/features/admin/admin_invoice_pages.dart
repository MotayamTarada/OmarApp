import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/external_links.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/money.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/status_views.dart';
import '../../models/admin.dart';
import '../../models/form_answer.dart' show formatApiDate;
import '../../models/invoice.dart';
import '../../models/offer.dart';
import '../../services/admin_api.dart';
import '../../services/customer_api.dart';
import '../invoices/invoice_pages.dart' show InvoiceDocument, invoiceStatusPill;
import '../request_form/engine/date_field.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/billing_widgets.dart';
import 'admin_scaffold.dart';
import 'line_items_editor.dart';

/// Default payment term in days (config.php billing.payment_days).
const invoicePaymentDays = 14;

// ---------------------------------------------------------------- list

/// `/admin/rechnungen?status=…`
class AdminInvoicesPage extends StatefulWidget {
  const AdminInvoicesPage({super.key, this.status});

  final InvoiceStatus? status;

  @override
  State<AdminInvoicesPage> createState() => _AdminInvoicesPageState();
}

class _AdminInvoicesPageState extends State<AdminInvoicesPage> {
  final List<Invoice> _items = [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await context.read<AdminApi>().invoices(status: widget.status, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(result.items);
        _page++;
        _hasMore = result.hasMore;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.palette.textMuted);
    final filters = <(String, InvoiceStatus?)>[
      (l10n.adminInvoicesAll, null),
      (l10n.invoiceStatusOffen, InvoiceStatus.offen),
      (l10n.invoiceStatusUeberfaellig, InvoiceStatus.ueberfaellig),
      (l10n.invoiceStatusBezahlt, InvoiceStatus.bezahlt),
      (l10n.invoiceStatusStorniert, InvoiceStatus.storniert),
      (l10n.invoiceStatusStorno, InvoiceStatus.storno),
    ];

    Widget list;
    if (_items.isEmpty && _loading) {
      list = const LoadingView();
    } else if (_items.isEmpty && _error != null) {
      list = ErrorView(title: l10n.loadError, details: describeError(l10n, _error!), onRetry: _load);
    } else if (_items.isEmpty) {
      list = ErrorView(title: l10n.adminInvoicesEmpty, icon: Icons.receipt_long_outlined);
    } else {
      list = Card(
        child: Column(
          children: [
            for (final i in _items)
              ListTile(
                key: ValueKey('admin-invoice-${i.id}'),
                minTileHeight: 72,
                title: Text(i.number, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  [
                    [i.customerName, i.requestNumber].whereType<String>().join(' · '),
                    if (i.cancelsNumber != null)
                      l10n.invoiceCancelsRef(i.cancelsNumber!)
                    else if (i.cancelledByNumber != null)
                      l10n.invoiceCancelledByRef(i.cancelledByNumber!)
                    else if (i.canMarkPaid)
                      l10n.invoiceDue(formatDate(i.dueDate))
                    else
                      l10n.invoiceIssued(formatDate(i.issueDate)),
                  ].join('\n'),
                  style: muted,
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatEuro(i.grossCents), style: text.titleSmall),
                    const SizedBox(height: 4),
                    invoiceStatusPill(l10n, i.status),
                  ],
                ),
                onTap: () => context.go('/admin/rechnungen/${i.id}'),
              ),
          ],
        ),
      );
    }

    return AdminScaffold(
      section: AdminSection.invoices,
      title: l10n.adminNavInvoices,
      child: AdminBody(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, status) in filters)
                ChoiceChip(
                  key: ValueKey('invoice-filter-${status?.apiValue ?? 'all'}'),
                  label: Text(label),
                  selected: widget.status == status,
                  onSelected: (_) => context.go(status == null ? '/admin/rechnungen' : '/admin/rechnungen?status=${status.apiValue}'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.adminInvoicesHint, style: muted),
          const SizedBox(height: 12),
          list,
          if (_hasMore && _items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Center(child: OutlinedButton(onPressed: _loading ? null : _load, child: Text(l10n.requestsLoadMore))),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- detail

/// `/admin/rechnungen/:id`: document, paid, cancel (Stornorechnung), PDF.
class AdminInvoicePage extends StatelessWidget {
  const AdminInvoicePage({super.key, required this.invoiceId});

  final int invoiceId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AdminApi>();
    return AsyncView<Invoice>(
      load: () => api.invoice(invoiceId),
      builder: (context, invoice, reload) => _AdminInvoiceBody(invoice: invoice, reload: reload),
    );
  }
}

class _AdminInvoiceBody extends StatefulWidget {
  const _AdminInvoiceBody({required this.invoice, required this.reload});

  final Invoice invoice;
  final VoidCallback reload;

  @override
  State<_AdminInvoiceBody> createState() => _AdminInvoiceBodyState();
}

class _AdminInvoiceBodyState extends State<_AdminInvoiceBody> {
  bool _busy = false;

  Invoice get i => widget.invoice;

  Future<void> _markPaid() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.adminInvoicePaidTitle),
        content: Text(l10n.adminInvoicePaidText(i.number, formatEuro(i.grossCents))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.confirm)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await context.read<AdminApi>().markInvoicePaid(i.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.adminInvoicePaidDone)));
      widget.reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final reason = await showDialog<String>(context: context, builder: (_) => _CancelDialog(invoice: i));
    if (reason == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _busy = true);
    try {
      final result = await context.read<AdminApi>().cancelInvoice(i.id, reason: reason);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.adminInvoiceCancelled(result.storno.number))));
      router.go('/admin/rechnungen/${result.storno.id}');
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
      widget.reload();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pdf() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final links = context.read<ExternalLinks>();
    final api = context.read<InvoicesApi>();
    setState(() => _busy = true);
    try {
      final opened = await links.open(await api.pdfLink(i.id));
      if (!opened) messenger.showSnackBar(SnackBar(content: Text(l10n.invoiceDownloadFailed)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.palette.textMuted);
    return AdminScaffold(
      section: AdminSection.invoices,
      title: i.isStorno ? '${l10n.invoiceStatusStorno} ${i.number}' : i.number,
      actions: [invoiceStatusPill(l10n, i.status)],
      child: AdminBody(
        children: [
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => context.go('/admin/rechnungen'),
                icon: const Icon(Icons.arrow_back),
                label: Text(l10n.adminNavInvoices),
              ),
              if (i.requestId != null)
                TextButton.icon(
                  key: const ValueKey('invoice-request'),
                  onPressed: () => context.go('/admin/anfragen/${i.requestId}'),
                  icon: const Icon(Icons.assignment_outlined),
                  label: Text(i.requestNumber),
                ),
            ],
          ),
          if (i.customerName != null) Text(l10n.adminInvoiceCustomer(i.customerName!), style: muted),
          const SizedBox(height: 12),
          InvoiceDocument(invoice: i, routePrefix: '/admin/rechnungen'),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('invoice-pdf'),
                onPressed: _busy ? null : _pdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(l10n.invoiceDownload),
              ),
              if (i.canCancel)
                OutlinedButton(
                  key: const ValueKey('invoice-cancel'),
                  style: OutlinedButton.styleFrom(foregroundColor: context.palette.error, side: BorderSide(color: context.palette.error)),
                  onPressed: _busy ? null : _cancel,
                  child: Text(l10n.adminInvoiceCancel),
                ),
              if (i.canMarkPaid)
                FilledButton.icon(
                  key: const ValueKey('invoice-paid'),
                  onPressed: _busy ? null : _markPaid,
                  icon: const Icon(Icons.check),
                  label: Text(l10n.adminInvoiceMarkPaid),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks for an optional reason; pops the reason ('' = none) or null (cancelled).
class _CancelDialog extends StatefulWidget {
  const _CancelDialog({required this.invoice});

  final Invoice invoice;

  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.adminInvoiceCancelTitle),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.adminInvoiceCancelText(widget.invoice.number)),
            if (widget.invoice.status == InvoiceStatus.bezahlt) ...[
              const SizedBox(height: 8),
              Text(l10n.adminInvoiceCancelPaid, style: TextStyle(color: context.palette.error, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cancel-reason'),
              controller: _reason,
              maxLength: 500,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(labelText: l10n.adminInvoiceCancelReason),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: const ValueKey('cancel-confirm'),
          style: FilledButton.styleFrom(backgroundColor: context.palette.error, foregroundColor: context.colors.onError),
          onPressed: () => Navigator.pop(context, _reason.text),
          child: Text(l10n.adminInvoiceCancel),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- new

/// `/admin/rechnungen/neu?anfrage=:id`: from an accepted offer or with own lines.
class AdminNewInvoicePage extends StatelessWidget {
  const AdminNewInvoicePage({super.key, required this.requestId});

  final int requestId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AdminApi>();
    return AsyncView<({AdminRequestDetail request, List<Offer> offers})>(
      load: () async {
        final request = await api.request(requestId);
        final accepted = request.offers.where((o) => o.status == OfferStatus.angenommen);
        final offers = await Future.wait([for (final o in accepted) api.offer(o.id)]);
        return (request: request, offers: offers);
      },
      builder: (context, data, _) => _NewInvoiceForm(request: data.request, offers: data.offers),
    );
  }
}

class _NewInvoiceForm extends StatefulWidget {
  const _NewInvoiceForm({required this.request, required this.offers});

  final AdminRequestDetail request;
  final List<Offer> offers;

  @override
  State<_NewInvoiceForm> createState() => _NewInvoiceFormState();
}

class _NewInvoiceFormState extends State<_NewInvoiceForm> {
  late bool _fromOffer = widget.offers.isNotEmpty;
  late Offer? _offer = widget.offers.firstOrNull;
  final List<LineDraft> _items = [LineDraft()];
  final _discount = TextEditingController(text: '0');
  final _notes = TextEditingController();
  DateTime _issue = today();
  DateTime _service = today();
  DateTime _due = today().add(const Duration(days: invoicePaymentDays));
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_discount, ..._items.expand((i) => [i.quantity, i.price])]) {
      c.addListener(_recalculate);
    }
  }

  void _recalculate() => setState(() {});

  @override
  void dispose() {
    for (final i in _items) {
      i.dispose();
    }
    _discount.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _addItem() {
    final item = LineDraft();
    item.quantity.addListener(_recalculate);
    item.price.addListener(_recalculate);
    setState(() => _items.add(item));
  }

  void _removeItem(LineDraft item) {
    setState(() {
      _items.remove(item);
      _errors = const {};
    });
    item.dispose();
  }

  Totals? get _preview {
    if (_fromOffer) return _offer?.totals;
    return OfferMath.totals(_items.map((i) => i.lineTotal), OfferMath.parseHundredths(_discount.text) ?? 0);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final errors = <String, String>{
      if (_issue.isAfter(today())) 'issue_date': l10n.adminInvoiceDatesError,
      if (_service.isAfter(_issue)) 'service_date': l10n.adminInvoiceDatesError,
      if (_due.isBefore(_issue)) 'due_date': l10n.adminInvoiceDatesError,
    };
    int? discount;
    if (!_fromOffer) {
      errors.addAll(lineDraftErrors(l10n, _items));
      discount = OfferMath.parseHundredths(_discount.text.isEmpty ? '0' : _discount.text);
      if (discount == null || discount > 10000) errors['discount_percent'] = l10n.builderDiscountRange;
    } else if (_offer == null) {
      errors['offer_id'] = l10n.adminInvoiceNoOffer;
    }
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _banner = l10n.formErrorSummary;
      });
      return;
    }
    final customer = widget.request.customer?.fullName ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.adminInvoiceCreateTitle),
        content: Text(l10n.adminInvoiceCreateText(formatEuro(_preview?.gross ?? 0), customer)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.adminInvoiceNew)),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final api = context.read<AdminApi>();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _errors = const {};
      _banner = null;
    });
    try {
      final created = await api.createInvoice({
        'request_id': widget.request.request.id,
        if (_fromOffer) 'offer_id': _offer!.id else ...{'items': lineDraftsJson(_items), 'discount_percent': discount! / 100},
        'issue_date': formatApiDate(_issue),
        'service_date': formatApiDate(_service),
        'due_date': formatApiDate(_due),
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
      });
      messenger.showSnackBar(SnackBar(content: Text(l10n.adminInvoiceCreated(created.number))));
      router.go('/admin/rechnungen/${created.id}');
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errors = e.fieldErrors;
          _banner = describeError(l10n, e);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = widget.request;
    final services = {for (final s in r.request.services) s.service.id: s.service.name};
    final preview = _preview;

    Widget date(String key, String label, DateTime value, ValueChanged<DateTime> onChanged, {DateTime? last}) => SizedBox(
          width: 220,
          child: DateField(
            key: ValueKey(key),
            label: label,
            value: value,
            allowClear: false,
            errorText: _errors[key.replaceFirst('invoice-', '').replaceAll('-', '_')],
            firstDate: DateTime(today().year - 2),
            lastDate: last ?? today().add(const Duration(days: 365)),
            onChanged: (d) => d == null ? null : setState(() => onChanged(d)),
          ),
        );

    return AdminScaffold(
      section: AdminSection.invoices,
      title: l10n.adminInvoiceNew,
      child: AdminBody(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/admin/anfragen/${r.request.id}'),
            icon: const Icon(Icons.arrow_back),
            label: Text(l10n.adminInvoiceFor(r.request.number, r.customer?.fullName ?? '')),
          ),
          if (_banner != null) ...[
            const SizedBox(height: 8),
            InfoBanner(key: const ValueKey('invoice-banner'), message: _banner!, icon: Icons.error_outline, isError: true),
          ],
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(l10n.adminInvoiceSourceOffer, key: const ValueKey('invoice-source-offer')), enabled: widget.offers.isNotEmpty),
              ButtonSegment(value: false, label: Text(l10n.adminInvoiceSourceCustom, key: const ValueKey('invoice-source-custom'))),
            ],
            selected: {_fromOffer},
            onSelectionChanged: (s) => setState(() {
              _fromOffer = s.first;
              _errors = const {};
            }),
          ),
          if (widget.offers.isEmpty) ...[
            const SizedBox(height: 8),
            Text(l10n.adminInvoiceNoOffer, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.textMuted)),
          ],
          const SizedBox(height: 16),
          if (_fromOffer && _offer != null)
            FormSection(
              title: l10n.offerItems,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.offers.length > 1)
                    DropdownButtonFormField<int>(
                      key: const ValueKey('invoice-offer'),
                      initialValue: _offer!.id,
                      isExpanded: true,
                      items: [
                        for (final o in widget.offers)
                          DropdownMenuItem(value: o.id, child: Text(l10n.adminInvoiceOfferLabel(o.number, formatEuro(o.grossCents)))),
                      ],
                      onChanged: (id) => setState(() => _offer = widget.offers.firstWhere((o) => o.id == id)),
                    )
                  else
                    Text(l10n.adminInvoiceOfferLabel(_offer!.number, formatEuro(_offer!.grossCents)), style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 12),
                  LineItemsView(items: _offer!.items),
                ],
              ),
            )
          else ...[
            if (_errors['items'] != null) Text(_errors['items']!, style: TextStyle(color: context.palette.error)),
            for (var i = 0; i < _items.length; i++) ...[
              LineItemEditor(
                key: _items[i].key,
                index: i,
                item: _items[i],
                services: services,
                units: lineUnits,
                types: lineTypes,
                errors: _errors,
                onChanged: _recalculate,
                onRemove: _items.length > 1 ? () => _removeItem(_items[i]) : null,
              ),
              const SizedBox(height: 12),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(key: const ValueKey('add-item'), onPressed: _addItem, icon: const Icon(Icons.add), label: Text(l10n.builderAddItem)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 160,
              child: TextField(
                key: const ValueKey('discount'),
                controller: _discount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.builderDiscount, errorText: _errors['discount_percent'], errorMaxLines: 3),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FormSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    date('invoice-issue-date', l10n.adminInvoiceIssueDate, _issue, (d) => _issue = d, last: today()),
                    date('invoice-service-date', l10n.adminInvoiceServiceDate, _service, (d) => _service = d, last: today()),
                    date('invoice-due-date', l10n.adminInvoiceDueDate, _due, (d) => _due = d),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('invoice-notes'),
                  controller: _notes,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: 2000,
                  decoration: InputDecoration(labelText: l10n.adminInvoiceNotes, counterText: ''),
                ),
                if (preview != null) ...[
                  const SizedBox(height: 16),
                  TotalsView(totals: preview),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              key: const ValueKey('invoice-create'),
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text(l10n.adminInvoiceNew),
            ),
          ),
        ],
      ),
    );
  }
}
