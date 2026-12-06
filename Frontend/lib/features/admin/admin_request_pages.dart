import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/enum_labels.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/status_views.dart';
import '../../models/admin.dart';
import '../../models/service_request.dart';
import '../../services/admin_api.dart';
import '../appointments/appointment_pages.dart' show appointmentStatusPill;
import '../catalog/widgets/service_card.dart';
import '../invoices/invoice_pages.dart' show invoiceStatusPill;
import '../offers/offer_pages.dart' show offerStatusPill;
import '../request_form/steps/step_widgets.dart';
import '../requests/request_detail_page.dart';
import '../requests/request_widgets.dart';
import '../shared/async_view.dart';
import '../shared/rating_widgets.dart';
import 'admin_scaffold.dart';

/// All requests, filterable by status (`/admin/anfragen?status=neu`).
class AdminRequestsPage extends StatefulWidget {
  const AdminRequestsPage({super.key, this.status});

  final RequestStatus? status;

  @override
  State<AdminRequestsPage> createState() => _AdminRequestsPageState();
}

class _AdminRequestsPageState extends State<AdminRequestsPage> {
  final List<AdminRequestRow> _items = [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context.read<AdminApi>().requests(status: widget.status, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _page = page.page;
        _hasMore = page.hasMore;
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
    final statuses = RequestStatus.values.where((s) => s != RequestStatus.unknown);

    Widget list;
    if (_items.isEmpty && _loading) {
      list = const LoadingView();
    } else if (_items.isEmpty && _error != null) {
      list = ErrorView(title: l10n.loadError, details: describeError(l10n, _error!), onRetry: _loadMore);
    } else if (_items.isEmpty) {
      list = ErrorView(title: l10n.adminNoRequests, icon: Icons.inbox_outlined);
    } else {
      list = Card(
        child: Column(
          children: [
            for (final r in _items)
              ListTile(
                key: ValueKey('admin-request-${r.id}'),
                minTileHeight: 72,
                title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  [
                    r.number,
                    r.customerIsGuest ? '${r.customerName} (${l10n.adminGuestBadge})' : r.customerName,
                    if (r.city != null) r.city!,
                    formatDate(r.createdAt),
                    l10n.adminOffersCount(r.offerCount),
                  ].join(' · '),
                ),
                trailing: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (r.unreadMessages > 0)
                      Badge(
                        label: Text('${r.unreadMessages}'),
                        backgroundColor: BrovialColors.highlight,
                        textColor: BrovialColors.black,
                        child: const Icon(Icons.chat_bubble_outline),
                      ),
                    RequestStatusChip(status: r.status),
                  ],
                ),
                onTap: () => context.go('/admin/anfragen/${r.id}'),
              ),
          ],
        ),
      );
    }

    return AdminScaffold(
      section: AdminSection.requests,
      title: l10n.adminNavRequests,
      child: AdminBody(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(label: Text(l10n.adminAll), selected: widget.status == null, onSelected: (_) => context.go('/admin/anfragen')),
              for (final s in statuses)
                ChoiceChip(
                  key: ValueKey('filter-${s.apiValue}'),
                  label: Text(statusLabel(l10n, s)),
                  selected: widget.status == s,
                  onSelected: (_) => context.go('/admin/anfragen?status=${s.apiValue}'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          list,
          if (_hasMore && _items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Center(
              child: OutlinedButton(onPressed: _loading ? null : _loadMore, child: Text(l10n.requestsLoadMore)),
            ),
          ],
        ],
      ),
    );
  }
}

/// One request: status workflow, customer, answers, media, offers.
class AdminRequestDetailPage extends StatelessWidget {
  const AdminRequestDetailPage({super.key, required this.requestId});

  final int requestId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AsyncView<AdminRequestDetail>(
      load: () => api.request(requestId),
      builder: (context, detail, reload) => AdminScaffold(
        section: AdminSection.requests,
        title: '${detail.request.number} · ${detail.request.summary.title}',
        actions: [RequestStatusChip(status: detail.request.summary.status)],
        child: _AdminRequestBody(detail: detail, reload: reload),
      ),
      errorTitle: l10n.requestDetailLoadError,
    );
  }
}

class _AdminRequestBody extends StatefulWidget {
  const _AdminRequestBody({required this.detail, required this.reload});

  final AdminRequestDetail detail;
  final VoidCallback reload;

  @override
  State<_AdminRequestBody> createState() => _AdminRequestBodyState();
}

class _AdminRequestBodyState extends State<_AdminRequestBody> {
  bool _busy = false;

  Future<void> _changeStatus(RequestStatus target) async {
    final l10n = context.l10n;
    final r = widget.detail.request;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.adminStatusConfirmTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.adminStatusConfirmText(r.number, statusLabel(l10n, target))),
            if (target == RequestStatus.storniert) ...[
              const SizedBox(height: 8),
              Text(
                l10n.adminCancelWarning,
                style: TextStyle(color: context.palette.error, fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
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
      await context.read<AdminApi>().setStatus(r.id, target);
      messenger.showSnackBar(SnackBar(content: Text(l10n.adminStatusChanged)));
      widget.reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final d = widget.detail;
    final r = d.request;
    final status = r.summary.status;
    final next = manualStatusTransitions[status] ?? const [];
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: context.palette.textMuted);
    final canOffer = status != RequestStatus.storniert && status != RequestStatus.abgeschlossen;

    final statusCard = FormSection(
      title: l10n.adminStatusTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (next.isEmpty)
            Text(l10n.adminStatusFinal, style: muted)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final target in next)
                  target == RequestStatus.storniert
                      ? OutlinedButton(
                          key: ValueKey('set-status-${target.apiValue}'),
                          onPressed: _busy ? null : () => _changeStatus(target),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: context.palette.error,
                            side: BorderSide(color: context.palette.error),
                          ),
                          child: Text(l10n.adminSetStatus(statusLabel(l10n, target))),
                        )
                      : FilledButton(
                          key: ValueKey('set-status-${target.apiValue}'),
                          onPressed: _busy ? null : () => _changeStatus(target),
                          child: Text(l10n.adminSetStatus(statusLabel(l10n, target))),
                        ),
              ],
            ),
          const SizedBox(height: 8),
          Text(l10n.adminStatusAuto, style: text.bodySmall?.copyWith(color: context.palette.textMuted)),
        ],
      ),
    );

    final customer = d.customer;
    final customerCard = FormSection(
      title: l10n.adminCustomer,
      child: customer == null
          ? const SizedBox.shrink()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => context.go('/admin/kunden/${customer.id}'),
                  child: Text(customer.fullName, style: text.titleMedium?.copyWith(decoration: TextDecoration.underline)),
                ),
                if (customer.isGuest) const _GuestBadge(),
                if (customer.company != null) Text(customer.company!),
                SelectableText(customer.email),
                if (customer.phone != null) SelectableText(customer.phone!),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('open-chat'),
                  onPressed: () => context.go('/admin/anfragen/${r.id}/chat'),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: Text(l10n.adminOpenChat),
                ),
                const SizedBox(height: 8),
                Text(l10n.requestAddress, style: text.labelLarge),
                Text(
                  [
                    r.street,
                    [r.zip, r.summary.city].whereType<String>().join(' '),
                  ].whereType<String>().join(', '),
                ),
                if (r.summary.preferredDate != null) Text(l10n.requestPreferredDate(formatDate(r.summary.preferredDate!)), style: muted),
                if (r.description != null) ...[const SizedBox(height: 8), Text(l10n.requestDescription, style: text.labelLarge), Text(r.description!)],
              ],
            ),
    );

    final offersCard = FormSection(
      title: l10n.adminOffersTitle,
      trailing: canOffer
          ? FilledButton.icon(
              key: const ValueKey('new-offer'),
              onPressed: () => context.go('/admin/anfragen/${r.id}/angebot'),
              icon: const Icon(Icons.add),
              label: Text(l10n.adminNewOffer),
            )
          : null,
      child: d.offers.isEmpty
          ? Text(l10n.adminNoOffers, style: muted)
          : Column(
              children: [
                for (final o in d.offers)
                  ListTile(
                    key: ValueKey('admin-offer-${o.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(o.number),
                    subtitle: Text([formatEuro(o.grossCents), if (o.validUntil != null) l10n.offerValidUntil(formatDate(o.validUntil!))].join(' · ')),
                    trailing: offerStatusPill(l10n, o.status),
                    onTap: () => context.go('/admin/angebote/${o.id}'),
                  ),
              ],
            ),
    );

    final appointmentsCard = FormSection(
      title: l10n.adminAppointmentsTitle,
      trailing: canOffer
          ? OutlinedButton.icon(
              key: const ValueKey('new-appointment'),
              onPressed: () => context.go('/admin/termine/neu?anfrage=${r.id}'),
              icon: const Icon(Icons.event),
              label: Text(l10n.adminNewAppointment),
            )
          : null,
      child: d.appointments.isEmpty
          ? Text(l10n.adminNoAppointments, style: muted)
          : Column(
              children: [
                for (final a in d.appointments)
                  ListTile(
                    key: ValueKey('request-appointment-${a.id}'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(formatTimeRange(a.startsAt, a.endsAt)),
                    subtitle: Text(a.employeeName ?? l10n.calendarUnassigned),
                    trailing: appointmentStatusPill(l10n, a.status),
                    onTap: () => context.go('/admin/termine/${a.id}'),
                  ),
              ],
            ),
    );

    final invoicesCard = FormSection(
      title: l10n.adminNavInvoices,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (d.invoices.isEmpty) Text(l10n.adminNoInvoices, style: muted),
          for (final i in d.invoices)
            ListTile(
              key: ValueKey('request-invoice-${i.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(i.number),
              subtitle: Text([formatEuro(i.grossCents), if (i.cancelsNumber != null) l10n.invoiceCancelsRef(i.cancelsNumber!)].join(' · ')),
              trailing: invoiceStatusPill(l10n, i.status),
              onTap: () => context.go('/admin/rechnungen/${i.id}'),
            ),
          if (status != RequestStatus.storniert) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey('new-invoice'),
              onPressed: () => context.go('/admin/rechnungen/neu?anfrage=${r.id}'),
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text(l10n.adminInvoiceNew),
            ),
          ],
        ],
      ),
    );

    final reviewCard = FormSection(
      key: const ValueKey('request-review'),
      title: l10n.adminRequestReview,
      child: d.review == null
          ? Text(l10n.adminNoReview, style: muted)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StarRating(rating: d.review!.rating, size: 24),
                if (d.review!.comment != null) ...[const SizedBox(height: 6), Text(d.review!.comment!)],
                Text(l10n.reviewGiven(formatDate(d.review!.createdAt)), style: muted),
              ],
            ),
    );

    final services = [
      for (final s in r.services)
        FormSection(
          leading: ServiceIconTile(icon: s.service.icon, size: 40),
          title: s.service.name,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (s.service.note != null) Text(l10n.requestNote(s.service.note!), style: muted),
              if (s.answers.isEmpty) Text(l10n.requestNoAnswers, style: muted),
              for (final a in s.answers) AnswerRow(label: a.label, value: formatSubmittedAnswer(l10n, a)),
            ],
          ),
        ),
    ];

    final media = r.media.isEmpty
        ? null
        : FormSection(
            title: l10n.requestMediaTitle,
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [for (final m in r.media) RequestMediaTile(key: ValueKey('admin-media-${m.id}'), media: m)],
            ),
          );

    return AdminBody(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 900) {
              return Column(
                children: [
                  statusCard,
                  const SizedBox(height: 16),
                  offersCard,
                  const SizedBox(height: 16),
                  appointmentsCard,
                  const SizedBox(height: 16),
                  invoicesCard,
                  if (status == RequestStatus.abgeschlossen) ...[const SizedBox(height: 16), reviewCard],
                  const SizedBox(height: 16),
                  customerCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      statusCard,
                      const SizedBox(height: 16),
                      offersCard,
                      const SizedBox(height: 16),
                      appointmentsCard,
                      const SizedBox(height: 16),
                      invoicesCard,
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      customerCard,
                      if (status == RequestStatus.abgeschlossen) ...[const SizedBox(height: 16), reviewCard],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        for (final s in services) ...[const SizedBox(height: 16), s],
        if (media != null) ...[const SizedBox(height: 16), media],
      ],
    );
  }
}

/// „Ohne Konto“: the customer sent the request without registering, so they
/// cannot accept offers in the app; reach them by phone or email.
class _GuestBadge extends StatelessWidget {
  const _GuestBadge();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Chip(
        key: const ValueKey('customer-guest-badge'),
        avatar: const Icon(Icons.person_off_outlined, size: 18),
        label: Text(context.l10n.adminGuestBadge),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
