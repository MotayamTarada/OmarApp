import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';

/// Admin sections. More are added with the later parts of step 8.
enum AdminSection {
  overview('/admin', Icons.dashboard_outlined),
  requests('/admin/anfragen', Icons.assignment_outlined),
  messages('/admin/nachrichten', Icons.forum_outlined),
  customers('/admin/kunden', Icons.people_outline),
  calendar('/admin/termine', Icons.calendar_month_outlined),
  employees('/admin/mitarbeiter', Icons.badge_outlined),
  services('/admin/leistungen', Icons.category_outlined),
  projects('/admin/referenzen', Icons.photo_library_outlined),
  invoices('/admin/rechnungen', Icons.receipt_long_outlined),
  reviews('/admin/bewertungen', Icons.star_outline);

  const AdminSection(this.path, this.icon);
  final String path;
  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
        AdminSection.overview => l10n.adminNavOverview,
        AdminSection.requests => l10n.adminNavRequests,
        AdminSection.customers => l10n.adminNavCustomers,
        AdminSection.calendar => l10n.adminNavCalendar,
        AdminSection.employees => l10n.adminNavEmployees,
        AdminSection.messages => l10n.adminNavMessages,
        AdminSection.services => l10n.adminNavServices,
        AdminSection.projects => l10n.adminNavReferences,
        AdminSection.invoices => l10n.adminNavInvoices,
        AdminSection.reviews => l10n.adminNavReviews,
      };
}

/// Admin page frame: side rail on wide screens, chip bar on narrow ones.
class AdminScaffold extends StatelessWidget {
  const AdminScaffold({super.key, required this.section, required this.title, required this.child, this.actions = const []});

  final AdminSection section;
  final String title;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wide = Breakpoints.isExpanded(context);
    final text = Theme.of(context).textTheme;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(wide ? 32 : 16, wide ? 28 : 16, wide ? 32 : 16, 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Semantics(header: true, child: Text(title, style: wide ? text.headlineMedium : text.headlineSmall)),
          if (actions.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ),
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(child: child),
      ],
    );

    if (wide) {
      return Row(
        children: [
          NavigationRail(
            extended: MediaQuery.sizeOf(context).width >= 1280,
            backgroundColor: context.palette.surfaceSubtle,
            indicatorColor: BrovialColors.highlight,
            selectedIndex: section.index,
            labelType: MediaQuery.sizeOf(context).width >= 1280 ? NavigationRailLabelType.none : NavigationRailLabelType.all,
            onDestinationSelected: (i) => context.go(AdminSection.values[i].path),
            destinations: [
              for (final s in AdminSection.values)
                NavigationRailDestination(icon: Icon(s.icon), label: Text(s.label(l10n))),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: content),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: context.palette.surfaceSubtle,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final s in AdminSection.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: Icon(s.icon, size: 18),
                      label: Text(s.label(l10n)),
                      selected: s == section,
                      onSelected: (_) => context.go(s.path),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(child: content),
      ],
    );
  }
}

/// Scrollable page body with the usual side padding.
class AdminBody extends StatelessWidget {
  const AdminBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final wide = Breakpoints.isExpanded(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(wide ? 32 : 16, 8, wide ? 32 : 16, 32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}
