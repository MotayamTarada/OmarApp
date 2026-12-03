import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/external_links.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/invoice.dart';
import '../../services/customer_api.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/billing_widgets.dart';

StatusPill invoiceStatusPill(AppLocalizations l10n, InvoiceStatus status) => switch (status) {
      InvoiceStatus.offen => StatusPill(label: l10n.invoiceStatusOffen, background: BrovialColors.yellow, foreground: BrovialColors.black),
      InvoiceStatus.ueberfaellig => StatusPill(label: l10n.invoiceStatusUeberfaellig, background: BrovialColors.error, foreground: BrovialColors.white),
      InvoiceStatus.bezahlt => StatusPill(label: l10n.invoiceStatusBezahlt, background: BrovialColors.black, foreground: BrovialColors.white),
      InvoiceStatus.storno => StatusPill(label: l10n.invoiceStatusStorno, background: BrovialColors.white, foreground: BrovialColors.black),
      _ => StatusPill(label: l10n.invoiceStatusStorniert, background: BrovialColors.grey200, foreground: BrovialColors.grey700),
    };

/// "Rechnungen".
class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<InvoicesApi>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.navInvoices),
          ContentWidth(
            verticalPadding: 32,
            maxWidth: 900,
            child: AsyncView<List<Invoice>>(
              load: api.list,
              builder: (context, invoices, _) {
                if (invoices.isEmpty) return ErrorView(title: l10n.invoicesEmpty, icon: Icons.receipt_long_outlined);
                final text = Theme.of(context).textTheme;
                final muted = text.bodySmall?.copyWith(color: BrovialColors.grey700);
                return Column(
                  children: [
                    for (final i in invoices)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: InkWell(
                            onTap: () => context.go('/rechnungen/${i.id}'),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(child: Text(i.number, style: text.titleMedium)),
                                      invoiceStatusPill(l10n, i.status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 16,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Text(formatEuro(i.grossCents), style: text.titleMedium),
                                      Text(l10n.invoiceIssued(formatDate(i.issueDate)), style: muted),
                                      if (i.cancelsNumber != null)
                                        Text(l10n.invoiceCancelsRef(i.cancelsNumber!), style: muted)
                                      else if (i.cancelledByNumber != null)
                                        Text(l10n.invoiceCancelledByRef(i.cancelledByNumber!), style: muted)
                                      else if (i.status != InvoiceStatus.bezahlt)
                                        Text(l10n.invoiceDue(formatDate(i.dueDate)), style: muted),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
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

class InvoiceDetailPage extends StatelessWidget {
  const InvoiceDetailPage({super.key, required this.invoiceId});

  final int invoiceId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<InvoicesApi>();
    return AsyncView<Invoice>(
      load: () => api.detail(invoiceId),
      builder: (context, invoice, _) => _InvoiceDetail(invoice: invoice),
    );
  }
}

class _InvoiceDetail extends StatefulWidget {
  const _InvoiceDetail({required this.invoice});

  final Invoice invoice;

  @override
  State<_InvoiceDetail> createState() => _InvoiceDetailState();
}

class _InvoiceDetailState extends State<_InvoiceDetail> {
  bool _busy = false;

  /// Gets a 5-minute link and opens it in the browser / PDF viewer.
  Future<void> _download() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final links = context.read<ExternalLinks>();
    final api = context.read<InvoicesApi>();
    setState(() => _busy = true);
    try {
      final uri = await api.pdfLink(widget.invoice.id);
      final opened = await links.open(uri);
      if (!opened) messenger.showSnackBar(SnackBar(content: Text(l10n.invoiceDownloadFailed)));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.invoiceDownloadFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final i = widget.invoice;
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: BrovialColors.grey700);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: i.number,
            subtitle: i.requestNumber,
            trailing: invoiceStatusPill(l10n, i.status),
          ),
          ContentWidth(
            verticalPadding: 32,
            maxWidth: 900,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InvoiceDocument(invoice: i, routePrefix: '/rechnungen'),
                if (i.canMarkPaid) ...[
                  const SizedBox(height: 16),
                  Text(l10n.invoicePaymentHint, style: muted),
                ],
                const SizedBox(height: 16),
                Align(
                  alignment: Breakpoints.isCompact(context) ? Alignment.center : Alignment.centerRight,
                  child: FilledButton.icon(
                    key: const ValueKey('invoice-pdf'),
                    onPressed: _busy ? null : _download,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(l10n.invoiceDownload),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dates, references (Storno ↔ original), lines, totals and notes of an
/// invoice. Shared by the customer page and the admin page ([routePrefix]
/// is where the linked invoices open).
class InvoiceDocument extends StatelessWidget {
  const InvoiceDocument({super.key, required this.invoice, required this.routePrefix});

  final Invoice invoice;
  final String routePrefix;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final i = invoice;
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: BrovialColors.grey700);
    Widget link(String label, int id, String key) => InkWell(
          key: ValueKey(key),
          onTap: () => context.go('$routePrefix/$id'),
          child: Text(label, style: const TextStyle(decoration: TextDecoration.underline, fontWeight: FontWeight.w600)),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 24,
          runSpacing: 4,
          children: [
            Text(l10n.invoiceIssued(formatDate(i.issueDate)), style: muted),
            if (i.serviceDate != null) Text(l10n.invoiceServiceDate(formatDate(i.serviceDate!)), style: muted),
            if (i.paidAt != null)
              Text(l10n.invoicePaidOn(formatDate(i.paidAt!)), style: muted)
            else if (i.canMarkPaid)
              Text(l10n.invoiceDue(formatDate(i.dueDate)), style: muted),
          ],
        ),
        if (i.isStorno && i.cancelsInvoiceId != null) ...[
          const SizedBox(height: 12),
          link(l10n.invoiceCancelsRef(i.cancelsNumber ?? ''), i.cancelsInvoiceId!, 'invoice-cancels'),
          const SizedBox(height: 4),
          Text(l10n.invoiceStornoHint(i.cancelsNumber ?? ''), style: muted),
          if (i.cancelReason != null) Text(l10n.invoiceCancelReason(i.cancelReason!), key: const ValueKey('invoice-reason')),
        ],
        if (i.cancelledById != null) ...[
          const SizedBox(height: 12),
          link(l10n.invoiceCancelledByRef(i.cancelledByNumber ?? ''), i.cancelledById!, 'invoice-cancelled-by'),
          const SizedBox(height: 4),
          Text(l10n.invoiceCancelledHint, style: muted),
        ],
        const SizedBox(height: 16),
        FormSection(
          title: l10n.offerItems,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LineItemsView(items: i.items),
              const SizedBox(height: 16),
              if (i.totals != null) TotalsView(totals: i.totals!),
            ],
          ),
        ),
        if (i.notes != null) ...[
          const SizedBox(height: 16),
          FormSection(title: l10n.offerNotes, child: Text(i.notes!)),
        ],
      ],
    );
  }
}
