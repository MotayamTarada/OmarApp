import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/offer.dart';
import '../../services/customer_api.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/billing_widgets.dart';

StatusPill offerStatusPill(AppLocalizations l10n, OfferStatus status) => switch (status) {
      OfferStatus.gesendet => StatusPill(label: l10n.offerStatusGesendet, background: BrovialColors.yellow, foreground: BrovialColors.black),
      OfferStatus.angenommen => StatusPill(label: l10n.offerStatusAngenommen, background: BrovialColors.black, foreground: BrovialColors.white),
      OfferStatus.abgelehnt => StatusPill(label: l10n.offerStatusAbgelehnt, background: BrovialColors.grey200, foreground: BrovialColors.grey700),
      OfferStatus.entwurf => StatusPill(label: l10n.offerStatusEntwurf, background: BrovialColors.white, foreground: BrovialColors.black),
      _ => StatusPill(label: l10n.offerStatusAbgelaufen, background: BrovialColors.grey200, foreground: BrovialColors.grey700),
    };

/// "Angebote": all offers the customer received.
class OffersPage extends StatelessWidget {
  const OffersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<OffersApi>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.navOffers),
          ContentWidth(
            verticalPadding: 32,
            maxWidth: 900,
            child: AsyncView<List<Offer>>(
              load: api.list,
              builder: (context, offers, _) {
                if (offers.isEmpty) return ErrorView(title: l10n.offersEmpty, icon: Icons.request_quote_outlined);
                return Column(
                  children: [
                    for (final offer in offers) ...[
                      _OfferCard(offer: offer),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});

  final Offer offer;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: BrovialColors.grey700);
    return Card(
      child: InkWell(
        onTap: () => context.go('/angebote/${offer.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(offer.number, style: muted)),
                  offerStatusPill(l10n, offer.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(offer.requestTitle, style: text.titleMedium),
              const SizedBox(height: 4),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(formatEuro(offer.grossCents), style: text.titleMedium),
                  Text(l10n.offerForRequest(offer.requestNumber), style: muted),
                  if (offer.validUntil != null && offer.canRespond)
                    Text(l10n.offerValidUntil(formatDate(offer.validUntil!)), style: muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One offer with items, totals and accept / decline.
class OfferDetailPage extends StatelessWidget {
  const OfferDetailPage({super.key, required this.offerId});

  final int offerId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<OffersApi>();
    return AsyncView<Offer>(
      load: () => api.detail(offerId),
      builder: (context, offer, reload) => _OfferDetail(offer: offer, reload: reload),
    );
  }
}

class _OfferDetail extends StatefulWidget {
  const _OfferDetail({required this.offer, required this.reload});

  final Offer offer;
  final VoidCallback reload;

  @override
  State<_OfferDetail> createState() => _OfferDetailState();
}

class _OfferDetailState extends State<_OfferDetail> {
  bool _busy = false;

  Future<void> _accept() async {
    final l10n = context.l10n;
    final offer = widget.offer;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.offerAcceptTitle),
        content: Text(l10n.offerAcceptText(offer.number, formatEuro(offer.grossCents))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.offerAccept)),
        ],
      ),
    );
    if (ok == true) await _run(() => context.read<OffersApi>().accept(offer.id), l10n.offerAccepted);
  }

  Future<void> _decline() async {
    final l10n = context.l10n;
    // null = cancelled, otherwise the (possibly empty) reason.
    final reason = await showDialog<String>(context: context, builder: (_) => const _DeclineDialog());
    if (reason != null && mounted) {
      await _run(() => context.read<OffersApi>().decline(widget.offer.id, reason: reason), l10n.offerDeclined);
    }
  }

  Future<void> _run(Future<Object?> Function() action, String success) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(success)));
      widget.reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
      widget.reload(); // e.g. expired meanwhile: show the current status
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final offer = widget.offer;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: BrovialColors.grey700);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: offer.number,
            subtitle: offer.requestTitle,
            trailing: offerStatusPill(l10n, offer.status),
          ),
          ContentWidth(
            verticalPadding: 32,
            maxWidth: 900,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 24,
                  runSpacing: 4,
                  children: [
                    Text(l10n.offerForRequest(offer.requestNumber), style: muted),
                    if (offer.validUntil != null) Text(l10n.offerValidUntil(formatDate(offer.validUntil!)), style: muted),
                  ],
                ),
                const SizedBox(height: 16),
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
                if (offer.canRespond) ...[
                  const SizedBox(height: 24),
                  Wrap(
                    alignment: Breakpoints.isCompact(context) ? WrapAlignment.start : WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      OutlinedButton(onPressed: _busy ? null : _decline, child: Text(l10n.offerDecline)),
                      FilledButton.icon(
                        onPressed: _busy ? null : _accept,
                        icon: const Icon(Icons.check_rounded),
                        label: Text(l10n.offerAccept),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for an optional decline reason. Owns its text controller, so it is
/// disposed only after the dialog's closing animation.
class _DeclineDialog extends StatefulWidget {
  const _DeclineDialog();

  @override
  State<_DeclineDialog> createState() => _DeclineDialogState();
}

class _DeclineDialogState extends State<_DeclineDialog> {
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
      title: Text(l10n.offerDeclineTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('decline-reason'),
            controller: _reason,
            maxLength: 1000,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(labelText: l10n.offerDeclineReason),
          ),
          Text(l10n.offerDeclineHint, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: BrovialColors.black, foregroundColor: BrovialColors.white),
          onPressed: () => Navigator.pop(context, _reason.text),
          child: Text(l10n.offerDecline),
        ),
      ],
    );
  }
}
