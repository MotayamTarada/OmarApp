import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatting.dart';
import '../../core/l10n/enum_labels.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../models/admin.dart';
import '../../models/service_request.dart';
import '../../services/admin_api.dart';
import '../catalog/widgets/service_grid.dart' show ResponsiveGrid;
import '../request_form/steps/step_widgets.dart';
import '../requests/request_widgets.dart';
import '../shared/async_view.dart';
import 'admin_scaffold.dart';

/// Admin overview: key figures, status distribution, next appointments, newest requests.
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AdminScaffold(
      section: AdminSection.overview,
      title: l10n.adminNavOverview,
      child: AsyncView<AdminDashboard>(
        load: api.dashboard,
        builder: (context, d, reload) => RefreshIndicator(
          onRefresh: () async => reload(),
          child: AdminBody(
            children: [
              _KpiGrid(d: d),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, constraints) {
                  final status = _StatusBars(d: d);
                  final upcoming = _Upcoming(d: d);
                  final recent = _Recent(d: d);
                  if (constraints.maxWidth < 900) {
                    return Column(children: [status, const SizedBox(height: 16), upcoming, const SizedBox(height: 16), recent]);
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Column(children: [status, const SizedBox(height: 16), recent])),
                      const SizedBox(width: 16),
                      Expanded(child: upcoming),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.d});

  final AdminDashboard d;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cards = [
      _Kpi(key: const ValueKey('kpi-new'), icon: Icons.fiber_new_outlined, label: l10n.kpiNewRequests, value: '${d.openRequests}', highlight: d.openRequests > 0, onTap: () => context.go('/admin/anfragen?status=neu')),
      _Kpi(key: const ValueKey('kpi-progress'), icon: Icons.construction_outlined, label: l10n.kpiInProgress, value: '${d.inProgress}', onTap: () => context.go('/admin/anfragen?status=in_arbeit')),
      _Kpi(key: const ValueKey('kpi-offers'), icon: Icons.request_quote_outlined, label: l10n.kpiOffersAwaiting, value: '${d.offersAwaiting}', detail: l10n.kpiOfferDrafts(d.offerDrafts), onTap: () => context.go('/admin/anfragen?status=angebot_erstellt')),
      _Kpi(key: const ValueKey('kpi-revenue'), icon: Icons.euro_outlined, label: l10n.kpiRevenueMonth, value: formatEuro(d.revenueMonthNet), detail: l10n.kpiRevenueYear(formatEuro(d.revenueYearNet))),
      _Kpi(key: const ValueKey('kpi-open-invoices'), icon: Icons.receipt_long_outlined, label: l10n.kpiOpenInvoices, value: '${d.openInvoices}', detail: l10n.kpiSum(formatEuro(d.openInvoicesSum)), onTap: () => context.go('/admin/rechnungen?status=offen')),
      _Kpi(key: const ValueKey('kpi-overdue'), icon: Icons.warning_amber_outlined, label: l10n.kpiOverdueInvoices, value: '${d.overdueInvoices}', detail: l10n.kpiSum(formatEuro(d.overdueInvoicesSum)), alert: d.overdueInvoices > 0, onTap: () => context.go('/admin/rechnungen?status=ueberfaellig')),
      _Kpi(key: const ValueKey('kpi-appointments'), icon: Icons.event_outlined, label: l10n.kpiAppointments, value: '${d.appointmentsNext7Days}', detail: l10n.kpiAppointmentsRequested(d.appointmentsRequested), onTap: () => context.go('/admin/termine')),
      _Kpi(
        key: const ValueKey('kpi-rating'),
        icon: Icons.star_outline,
        label: l10n.kpiRating,
        value: d.reviewAverage == null ? l10n.kpiRatingNone : '${formatNumber(d.reviewAverage!)} ★',
        detail: l10n.adminReviewsCount(d.reviewCount),
        onTap: () => context.go('/admin/bewertungen'),
      ),
      _Kpi(key: const ValueKey('kpi-messages'), icon: Icons.chat_bubble_outline, label: l10n.kpiUnreadMessages, value: '${d.unreadMessages}', highlight: d.unreadMessages > 0, onTap: () => context.go('/admin/nachrichten?filter=unread')),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return ResponsiveGrid(columns: w < 520 ? 2 : (w < 900 ? 3 : 4), spacing: 12, children: cards);
      },
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
    this.onTap,
    this.highlight = false,
    this.alert = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? detail;
  final VoidCallback? onTap;
  final bool highlight;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bg = alert ? context.palette.errorSoft : (highlight ? context.palette.accentSoft : context.palette.surfaceRaised);
    return Card(
      color: bg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: alert ? context.palette.error : (highlight ? context.palette.onAccentSoft : context.palette.text)),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              ),
              Text(label, style: text.bodyMedium),
              if (detail != null) Text(detail!, style: text.bodySmall?.copyWith(color: context.palette.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBars extends StatelessWidget {
  const _StatusBars({required this.d});

  final AdminDashboard d;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final max = d.byStatus.values.fold<int>(1, (a, b) => b > a ? b : a);
    return FormSection(
      title: l10n.adminStatusOverview,
      child: Column(
        children: [
          for (final MapEntry(key: status, value: count) in d.byStatus.entries)
            InkWell(
              onTap: () => context.go('/admin/anfragen?status=${status.apiValue}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(width: 130, child: Text(statusLabel(l10n, status))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: count / max,
                          minHeight: 10,
                          color: status == RequestStatus.neu ? BrovialColors.yellow : context.palette.text,
                          backgroundColor: context.palette.surfaceMuted,
                        ),
                      ),
                    ),
                    SizedBox(width: 40, child: Text('$count', textAlign: TextAlign.right, key: ValueKey('status-count-${status.apiValue}'))),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Upcoming extends StatelessWidget {
  const _Upcoming({required this.d});

  final AdminDashboard d;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.textMuted);
    return FormSection(
      title: l10n.adminUpcoming,
      child: d.upcoming.isEmpty
          ? Text(l10n.adminNoUpcoming, style: muted)
          : Column(
              children: [
                for (final a in d.upcoming)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(a.status == 'angefragt' ? Icons.help_outline : Icons.event_available_outlined),
                    title: Text('${formatWeekdayDate(a.startsAt)}, ${formatTime(a.startsAt)}–${formatTime(a.endsAt)}'),
                    subtitle: Text([a.customerName, a.employeeName, a.title].whereType<String>().join(' · ')),
                    onTap: () => context.go('/admin/termine/${a.id}'),
                  ),
              ],
            ),
    );
  }
}

class _Recent extends StatelessWidget {
  const _Recent({required this.d});

  final AdminDashboard d;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormSection(
      title: l10n.adminRecentRequests,
      child: Column(
        children: [
          for (final r in d.recentRequests)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${r.number} · ${r.customerName} · ${formatDate(r.createdAt)}'),
              trailing: RequestStatusChip(status: r.status),
              onTap: () => context.go('/admin/anfragen/${r.id}'),
            ),
        ],
      ),
    );
  }
}
