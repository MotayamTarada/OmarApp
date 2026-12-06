import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/brovial_logo.dart';
import '../../models/project_location.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/notifications_provider.dart';
import '../request_form/guest_request_session.dart';
import '../request_form/pending_request.dart';

/// App frame: black app bar with inline navigation on wide screens and a
/// navigation drawer on narrow ones. [child] is the current page.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.location, required this.child});

  /// Current path, used to highlight the active navigation entry.
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (location == AppRoutes.home && Breakpoints.isExpanded(context)) {
      return Theme(
        data: AppTheme.originalDesktop(Theme.of(context).brightness),
        child: Builder(builder: (context) => _buildShell(context, original: true)),
      );
    }
    return _buildShell(context);
  }

  Widget _buildShell(BuildContext context, {bool original = false}) {
    // Full link bar only where all links, buttons and the logo fit (guest,
    // customer and admin, German and English); narrower screens get the menu.
    final auth = context.watch<AuthProvider>();
    final wide = MediaQuery.sizeOf(context).width >= fullNavBarWidth(auth);
    final l10n = context.l10n;
    final home = location == AppRoutes.home;
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: original ? 68 : (home ? 70 : 72),
        backgroundColor: original ? palette.ink : palette.surface,
        foregroundColor: original ? palette.onInk : palette.text,
        surfaceTintColor: Colors.transparent,
        titleSpacing: wide ? 32 : 16,
        title: Semantics(
          button: true,
          label: l10n.navHome,
          child: InkWell(
            onTap: () => context.go(AppRoutes.home),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: original
                  ? const BrovialLogo(original: true)
                  : const BrovialLogo(onDark: false, size: 29, handwerk: true),
            ),
          ),
        ),
        actions: [
          if (!home || !Breakpoints.isCompact(context)) const LanguageSwitch(),
          if (auth.isAuthenticated)
            const _NotificationBell()
          else if (home && !wide)
            IconButton(
              tooltip: l10n.navNotifications,
              onPressed: () => context.go(AppRoutes.notifications),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
          if (wide) ..._wideActions(context, auth, original: original),
          if (!wide)
            Builder(
              builder: (context) =>
                  IconButton(tooltip: l10n.navMenu, icon: Icon(home ? Icons.account_circle_outlined : Icons.menu_rounded), onPressed: () => Scaffold.of(context).openEndDrawer()),
            ),
          SizedBox(width: wide ? 24 : 8),
        ],
      ),
      endDrawer: wide ? null : _NavDrawer(location: location),
      body: child,
      bottomNavigationBar: home && Breakpoints.isCompact(context) && !auth.isAdmin
          ? const _HomeNavigation()
          : null,
    );
  }

  List<Widget> _wideActions(BuildContext context, AuthProvider auth, {required bool original}) {
    final l10n = context.l10n;
    return [
      _BarLink(label: l10n.navServices, path: AppRoutes.services, location: location, onDark: original),
      _BarLink(label: l10n.navReferences, path: AppRoutes.references, location: location, onDark: original),
      _BarLink(label: l10n.navContact, path: AppRoutes.contact, location: location, onDark: original),
      if (auth.isCustomer) _BarLink(label: l10n.navRequests, path: AppRoutes.requests, location: location, onDark: original),
      if (auth.isAdmin) _BarLink(label: l10n.navAdmin, path: AppRoutes.admin, location: location, onDark: original),
      const SizedBox(width: 12),
      if (auth.isAuthenticated) ...[
        if (auth.isCustomer) ...[
          FilledButton(onPressed: () => context.go(AppRoutes.newRequest), child: Text(l10n.homeCtaStartRequest)),
          const SizedBox(width: 8),
        ],
        _AccountMenu(name: auth.user?.firstName ?? ''),
      ] else ...[
        _BarLink(label: l10n.navLogin, path: AppRoutes.login, location: location, onDark: original),
        const SizedBox(width: 8),
        FilledButton(onPressed: () => context.go(AppRoutes.register), child: Text(l10n.navRegister)),
      ],
    ];
  }
}

/// Logs out, returns to the start page and confirms with a snackbar.
Future<void> logoutAndGoHome(BuildContext context) async {
  final router = GoRouter.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final auth = context.read<AuthProvider>();
  final message = context.l10n.loggedOut;
  context.read<PendingRequestStore>().clear();
  context.read<GuestRequestSession>().clear();
  context.read<ProjectLocation>().value = null;

  router.go(AppRoutes.home);
  await auth.logout();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// From this width the app bar shows its links instead of the menu button.
/// Customers have more entries ("Meine Anfragen", "Anfrage starten").
double fullNavBarWidth(AuthProvider auth) => auth.isCustomer ? 1360 : 1200;

bool _isActive(String location, String path) => path == AppRoutes.home ? location == AppRoutes.home : location == path || location.startsWith('$path/');

class _HomeNavigation extends StatelessWidget {
  const _HomeNavigation();

  @override
  Widget build(BuildContext context) {
    final german = Localizations.localeOf(context).languageCode == 'de';
    final p = context.palette;
    final entries = [
      (Icons.home_outlined, 'Home', AppRoutes.home),
      (Icons.assignment_outlined, german ? 'Aufträge' : 'Orders', AppRoutes.requests),
      (Icons.add, german ? 'Anfrage' : 'Request', AppRoutes.newRequest),
      (Icons.chat_bubble_outline, 'Chat', AppRoutes.messages),
      (Icons.person_outline, german ? 'Profil' : 'Profile', AppRoutes.account),
    ];
    return ColoredBox(
      color: p.surface,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: p.accentSoft))),
          child: Row(
            children: [
              for (final (icon, label, route) in entries)
                Expanded(
                  child: TextButton(
                    onPressed: () => context.go(route),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      foregroundColor: p.text,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (route == AppRoutes.newRequest)
                          CircleAvatar(
                            radius: 16, backgroundColor: p.ink, foregroundColor: p.onInk,
                            child: Icon(icon, size: 18),
                          )
                        else
                          SizedBox(height: 32, child: Icon(icon, size: 20)),
                        Text(label, textAlign: TextAlign.center,
                            style: context.textStyles.labelSmall?.copyWith(fontSize: 10)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarLink extends StatelessWidget {
  const _BarLink({required this.label, required this.path, required this.location, this.onDark = false});

  final String label;
  final String path;
  final String location;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final active = _isActive(location, path);
    final p = context.palette;
    return Semantics(
      selected: active,
      child: TextButton(
        onPressed: () => context.go(path),
        style: TextButton.styleFrom(
          foregroundColor: active ? p.accent : (onDark ? p.onInk : p.text),
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(height: 4),
            // Underline marks the current page (not only the color).
            AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.fast),
              height: 2,
              width: active ? 20 : 0,
              decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(1)),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountMenu extends StatelessWidget {
  const _AccountMenu({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final customer = context.watch<AuthProvider>().isCustomer;
    final entries = <(String, IconData, String)>[
      (AppRoutes.account, Icons.person_rounded, l10n.navAccount),
      if (customer) ...[
        (AppRoutes.offers, Icons.request_quote_rounded, l10n.navOffers),
        (AppRoutes.appointments, Icons.event_rounded, l10n.navAppointments),
        (AppRoutes.messages, Icons.chat_bubble_rounded, l10n.navMessages),
        (AppRoutes.invoices, Icons.receipt_long_rounded, l10n.navInvoices),
      ],
    ];
    return PopupMenuButton<String>(
      tooltip: l10n.navAccount,
      position: PopupMenuPosition.under,
      onSelected: (value) {
        if (value == 'logout') {
          logoutAndGoHome(context);
        } else {
          context.go(value);
        }
      },
      itemBuilder: (_) => [
        for (final (path, icon, label) in entries)
          PopupMenuItem(
            value: path,
            child: ListTile(leading: Icon(icon), title: Text(label), contentPadding: EdgeInsets.zero),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'logout',
          child: ListTile(leading: const Icon(Icons.logout_rounded), title: Text(l10n.navLogout), contentPadding: EdgeInsets.zero),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: CircleAvatar(
          radius: 20,
          backgroundColor: BrovialColors.highlight,
          foregroundColor: BrovialColors.black,
          child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }
}

class _NavDrawer extends StatelessWidget {
  const _NavDrawer({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthProvider>();

    Widget item(IconData icon, String label, String path) {
      final active = _isActive(location, path);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: 2),
        child: ListTile(
        leading: Icon(icon, color: active ? context.palette.onAccentSoft : context.palette.text),
        title: Text(label, style: TextStyle(fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
        selected: active,
        selectedTileColor: context.palette.accentSoft,
        selectedColor: context.palette.onAccentSoft,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
        minTileHeight: 52,
        onTap: () {
          Navigator.of(context).pop();
          context.go(path);
        },
      ),
      );
    }

    return Drawer(
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.s16),
        children: [
          Container(
            color: context.palette.surface,
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrovialLogo(onDark: false, handwerk: true),
                const SizedBox(height: 8),
                Text(auth.user?.fullName ?? l10n.appTagline, style: TextStyle(color: context.palette.textMuted)),
                if (location == AppRoutes.home && Breakpoints.isCompact(context))
                  DefaultTextStyle.merge(
                    style: TextStyle(color: context.palette.text),
                    child: const LanguageSwitch(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          item(Icons.home_rounded, l10n.navHome, AppRoutes.home),
          item(Icons.handyman_rounded, l10n.navServices, AppRoutes.services),
          item(Icons.photo_library_rounded, l10n.navReferences, AppRoutes.references),
          item(Icons.contact_phone_rounded, l10n.navContact, AppRoutes.contact),
          if (auth.isAuthenticated) ...[
            if (auth.isCustomer) ...[
              item(Icons.add_circle_rounded, l10n.homeCtaStartRequest, AppRoutes.newRequest),
              item(Icons.assignment_rounded, l10n.navRequests, AppRoutes.requests),
              item(Icons.request_quote_rounded, l10n.navOffers, AppRoutes.offers),
              item(Icons.event_rounded, l10n.navAppointments, AppRoutes.appointments),
              item(Icons.chat_bubble_rounded, l10n.navMessages, AppRoutes.messages),
              item(Icons.receipt_long_rounded, l10n.navInvoices, AppRoutes.invoices),
            ],
            item(Icons.notifications_rounded, l10n.navNotifications, AppRoutes.notifications),
            item(Icons.person_rounded, l10n.navAccount, AppRoutes.account),
            if (auth.isAdmin) item(Icons.dashboard_rounded, l10n.navAdmin, AppRoutes.admin),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
              child: ListTile(
                leading: Icon(Icons.logout_rounded, color: context.palette.text),
                title: Text(l10n.navLogout),
                shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                minTileHeight: 52,
                onTap: () {
                  Navigator.of(context).pop();
                  logoutAndGoHome(context);
                },
              ),
            ),
          ] else ...[
            const Divider(),
            item(Icons.login_rounded, l10n.navLogin, AppRoutes.login),
            item(Icons.person_add_alt_1_rounded, l10n.navRegister, AppRoutes.register),
          ],
        ],
      ),
    );
  }
}

/// Bell with the unread count; opens the notifications page.
class _NotificationBell extends StatelessWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unread = context.watch<NotificationsProvider>().unread;
    return IconButton(
      key: const ValueKey('notification-bell'),
      tooltip: l10n.navNotifications,
      onPressed: () => context.go(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        backgroundColor: BrovialColors.highlight,
        textColor: BrovialColors.black,
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}

/// DE / EN switch in the app bar. Language names are shown in their own language.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  static const _names = {'de': 'Deutsch', 'en': 'English'};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.watch<LocaleProvider>();
    final code = locale.languageCode;
    final compact = Breakpoints.isCompact(context);
    return PopupMenuButton<String>(
      key: const ValueKey('language-switch'),
      tooltip: l10n.languageCurrent(_names[code]!),
      position: PopupMenuPosition.under,
      onSelected: locale.setLanguage,
      itemBuilder: (_) => [
        for (final c in LocaleProvider.supported)
          CheckedPopupMenuItem<String>(key: ValueKey('language-$c'), value: c, checked: c == code, child: Text(_names[c]!)),
      ],
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Phones: no globe, so bell, switch and menu fit next to the logo.
            if (!compact) ...[const Icon(Icons.language_rounded, size: 20), const SizedBox(width: 4)],
            Text(code.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
