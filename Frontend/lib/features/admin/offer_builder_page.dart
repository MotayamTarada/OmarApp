import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/money.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/info_banner.dart';
import '../../models/admin.dart';
import '../../models/form_answer.dart' show formatApiDate;
import '../../models/offer.dart';
import '../../models/question.dart';
import '../../services/admin_api.dart';
import '../offers/offer_pages.dart' show offerStatusPill;
import '../request_form/engine/date_field.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/billing_widgets.dart';
import 'admin_scaffold.dart';
import 'line_items_editor.dart';

/// New offer for a request (`/admin/anfragen/:id/angebot`) or an existing one
/// (`/admin/angebote/:id`: editable while a draft, read-only afterwards).
class OfferBuilderPage extends StatelessWidget {
  const OfferBuilderPage({super.key, this.requestId, this.offerId}) : assert(requestId != null || offerId != null);

  final int? requestId;
  final int? offerId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AdminApi>();
    return AsyncView<({AdminRequestDetail request, Offer? offer})>(
      load: () async {
        final offer = offerId == null ? null : await api.offer(offerId!);
        final request = await api.request(offer?.requestId ?? requestId!);
        return (request: request, offer: offer);
      },
      builder: (context, data, _) {
        final offer = data.offer;
        if (offer != null && offer.status != OfferStatus.entwurf) {
          return _ReadOnlyOffer(offer: offer, request: data.request);
        }
        return _OfferEditor(request: data.request, offer: offer);
      },
    );
  }
}

class _ReadOnlyOffer extends StatelessWidget {
  const _ReadOnlyOffer({required this.offer, required this.request});

  final Offer offer;
  final AdminRequestDetail request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdminScaffold(
      section: AdminSection.requests,
      title: l10n.builderTitleEdit(offer.number),
      actions: [offerStatusPill(l10n, offer.status)],
      child: AdminBody(
        children: [
          InfoBanner(message: l10n.builderReadOnly),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () => context.go('/admin/anfragen/${offer.requestId}'),
            icon: const Icon(Icons.arrow_back),
            label: Text(l10n.builderFor(offer.requestNumber, request.customer?.fullName ?? '')),
          ),
          const SizedBox(height: 8),
          FormSection(
            title: l10n.offerItems,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LineItemsView(items: offer.items),
                const SizedBox(height: 16),
                if (offer.totals != null) TotalsView(totals: offer.totals!),
              ],
            ),
          ),
          if (offer.notes != null) ...[
            const SizedBox(height: 16),
            FormSection(title: l10n.offerNotes, child: Text(offer.notes!)),
          ],
        ],
      ),
    );
  }
}

class _OfferEditor extends StatefulWidget {
  const _OfferEditor({required this.request, this.offer});

  final AdminRequestDetail request;
  final Offer? offer;

  @override
  State<_OfferEditor> createState() => _OfferEditorState();
}

class _OfferEditorState extends State<_OfferEditor> {
  final List<LineDraft> _items = [];
  final _discount = TextEditingController(text: '0');
  final _notes = TextEditingController();
  late DateTime _validUntil;
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  static const _units = ['m2', 'm', 'stueck', 'std', 'pauschal'];
  static const _types = ['leistung', 'material', 'sonstiges'];

  @override
  void initState() {
    super.initState();
    final offer = widget.offer;
    if (offer != null) {
      for (final i in offer.items) {
        _items.add(LineDraft(
          description: i.description,
          quantity: OfferMath.formatInput((i.quantity * 100).round()),
          price: OfferMath.formatInput(i.unitPriceCents, keepCents: true),
          unit: i.unit,
          type: i.itemType,
        ));
      }
      _discount.text = OfferMath.formatInput(offer.totals?.discountPercent ?? 0);
      _notes.text = offer.notes ?? '';
      _validUntil = offer.validUntil ?? today().add(const Duration(days: 30));
    } else {
      _prefillFromRequest();
      _validUntil = today().add(const Duration(days: 30));
    }
    if (_items.isEmpty) _items.add(LineDraft());
    for (final c in [_discount, ..._items.expand((i) => [i.quantity, i.price])]) {
      c.addListener(_recalculate);
    }
  }

  /// One line per requested service: its name and the first quantity the customer gave.
  void _prefillFromRequest() {
    for (final s in widget.request.request.services) {
      final quantityAnswer = s.answers.where((a) => a.fieldType == FieldType.number && a.unit != null && a.value is num).firstOrNull;
      _items.add(LineDraft(
        description: s.service.name,
        quantity: quantityAnswer == null ? '1' : OfferMath.formatInput(((quantityAnswer.value! as num) * 100).round()),
        unit: switch (quantityAnswer?.unit) {
          QuantityUnit.squareMeters => 'm2',
          QuantityUnit.meters => 'm',
          QuantityUnit.pieces => 'stueck',
          null => 'pauschal',
        },
        serviceId: s.service.id,
      ));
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

  /// Client-side checks with the server's rules; returns the request body or null.
  Map<String, Object?>? _validate(AppLocalizations l10n) {
    final errors = lineDraftErrors(l10n, _items);
    final discount = OfferMath.parseHundredths(_discount.text.isEmpty ? '0' : _discount.text);
    if (discount == null || discount > 10000) errors['discount_percent'] = l10n.builderDiscountRange;
    setState(() {
      _errors = errors;
      _banner = errors.isEmpty ? null : l10n.formErrorSummary;
    });
    if (errors.isNotEmpty) return null;
    return {
      'items': lineDraftsJson(_items),
      'discount_percent': discount! / 100,
      'valid_until': formatApiDate(_validUntil),
      if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
    };
  }

  Future<void> _save({required bool send}) async {
    final l10n = context.l10n;
    final body = _validate(l10n);
    if (body == null) return;
    final api = context.read<AdminApi>();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final customer = widget.request.customer?.fullName ?? '';

    if (send) {
      final preview = OfferMath.totals(_items.map((i) => i.lineTotal), OfferMath.parseHundredths(_discount.text) ?? 0);
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.builderSendTitle),
          content: Text(l10n.builderSendText(formatEuro(preview.gross), customer)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.builderSaveSend)),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _busy = true);
    try {
      final saved = widget.offer == null
          ? await api.createOffer(widget.request.request.id, body)
          : await api.updateOffer(widget.offer!.id, body);
      if (send) {
        await api.sendOffer(saved.id);
        messenger.showSnackBar(SnackBar(content: Text(l10n.builderSent)));
        router.go('/admin/anfragen/${saved.requestId}');
      } else {
        messenger.showSnackBar(SnackBar(content: Text(l10n.builderSaved)));
        router.go('/admin/angebote/${saved.id}');
      }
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
    final totals = OfferMath.totals(_items.map((i) => i.lineTotal), OfferMath.parseHundredths(_discount.text) ?? 0);
    final services = {for (final s in r.request.services) s.service.id: s.service.name};

    return AdminScaffold(
      section: AdminSection.requests,
      title: widget.offer == null ? l10n.builderTitleNew : l10n.builderTitleEdit(widget.offer!.number),
      actions: [if (widget.offer != null) offerStatusPill(l10n, widget.offer!.status)],
      child: AdminBody(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/admin/anfragen/${r.request.id}'),
            icon: const Icon(Icons.arrow_back),
            label: Text(l10n.builderFor(r.request.number, r.customer?.fullName ?? '')),
          ),
          if (_banner != null) ...[
            const SizedBox(height: 8),
            InfoBanner(key: const ValueKey('builder-banner'), message: _banner!, icon: Icons.error_outline, isError: true),
          ],
          if (_errors['items'] != null || _errors['total'] != null) ...[
            const SizedBox(height: 8),
            Text(_errors['items'] ?? _errors['total']!, style: TextStyle(color: context.palette.error)),
          ],
          const SizedBox(height: 8),
          for (var i = 0; i < _items.length; i++) ...[
            LineItemEditor(
              key: _items[i].key,
              index: i,
              item: _items[i],
              services: services,
              units: _units,
              types: _types,
              errors: _errors,
              onChanged: _recalculate,
              onRemove: _items.length > 1 ? () => _removeItem(_items[i]) : null,
            ),
            const SizedBox(height: 12),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: const ValueKey('add-item'),
              onPressed: _addItem,
              icon: const Icon(Icons.add),
              label: Text(l10n.builderAddItem),
            ),
          ),
          const SizedBox(height: 16),
          FormSection(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 560;
                final discount = SizedBox(
                  width: narrow ? double.infinity : 160,
                  child: TextField(
                    key: const ValueKey('discount'),
                    controller: _discount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: l10n.builderDiscount, errorText: _errors['discount_percent']),
                  ),
                );
                final valid = SizedBox(
                  width: narrow ? double.infinity : 240,
                  child: DateField(
                    key: const ValueKey('valid-until'),
                    label: l10n.builderValidUntil,
                    value: _validUntil,
                    allowClear: false,
                    errorText: _errors['valid_until'],
                    firstDate: today(),
                    lastDate: today().add(const Duration(days: 365)),
                    onChanged: (d) => setState(() => _validUntil = d ?? _validUntil),
                  ),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(spacing: 16, runSpacing: 16, children: [discount, valid]),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _notes,
                      minLines: 2,
                      maxLines: 6,
                      maxLength: 5000,
                      decoration: InputDecoration(labelText: l10n.builderNotes, errorText: _errors['notes'], counterText: ''),
                    ),
                    const SizedBox(height: 16),
                    TotalsView(totals: totals),
                    const SizedBox(height: 8),
                    Text(l10n.builderPreviewHint, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.textMuted)),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 12,
            runSpacing: 12,
            children: [
              OutlinedButton(
                key: const ValueKey('save-draft'),
                onPressed: _busy ? null : () => _save(send: false),
                child: Text(l10n.builderSaveDraft),
              ),
              FilledButton.icon(
                key: const ValueKey('save-send'),
                onPressed: _busy ? null : () => _save(send: true),
                icon: const Icon(Icons.send_rounded),
                label: Text(l10n.builderSaveSend),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
