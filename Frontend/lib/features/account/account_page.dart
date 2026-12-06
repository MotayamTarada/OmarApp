import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/brovial_button.dart';
import '../../core/widgets/brovial_card.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../shell/app_shell.dart';

/// Profile of the signed-in user (from login or GET /auth/me), appearance
/// (system / light / dark) and logout.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = context.textStyles;
    final p = context.palette;
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink(); // router redirects

    final role = switch (user.role) {
      UserRole.customer => l10n.roleCustomer,
      UserRole.admin => l10n.roleAdmin,
      UserRole.employee => l10n.roleEmployee,
    };
    final rows = <(IconData, String, String?)>[
      (Icons.mail_rounded, l10n.accountEmail, user.email),
      (Icons.phone_rounded, l10n.accountPhone, user.phone),
      (Icons.business_rounded, l10n.accountCompany, user.company),
      (Icons.place_rounded, l10n.accountAddress, user.address),
    ];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.accountTitle, subtitle: user.fullName),
          ContentWidth(
            verticalPadding: AppSpacing.s48,
            maxWidth: 760,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BrovialCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: AppSpacing.card,
                        child: Row(
                          children: [
                            ExcludeSemantics(
                              child: CircleAvatar(
                                radius: 28,
                                backgroundColor: BrovialColors.highlight,
                                foregroundColor: BrovialColors.black,
                                child: Text(
                                  user.firstName.isEmpty ? '?' : user.firstName.characters.first.toUpperCase(),
                                  style: text.titleLarge?.copyWith(color: BrovialColors.black),
                                ),
                              ),
                            ),
                            Gap.w16,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(user.fullName, style: text.titleLarge),
                                  Gap.h8,
                                  Semantics(
                                    label: '${l10n.accountRole}: ',
                                    child: StatusChip(label: role, tone: StatusTone.neutral, icon: Icons.badge_rounded, dense: true),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: p.border),
                      for (final (icon, label, value) in rows)
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24, vertical: AppSpacing.s4),
                          leading: Icon(icon, color: p.textMuted),
                          title: Text(label, style: text.labelMedium?.copyWith(color: p.textMuted)),
                          subtitle: Text(
                            value ?? l10n.accountNotProvided,
                            style: text.bodyLarge?.copyWith(color: value == null ? p.textSubtle : p.text),
                          ),
                        ),
                      Gap.h8,
                    ],
                  ),
                ),
                Gap.h24,
                const _AppearanceCard(),
                Gap.h32,
                Align(
                  alignment: Alignment.centerLeft,
                  child: BrovialButton.secondary(
                    label: l10n.navLogout,
                    icon: Icons.logout_rounded,
                    onPressed: () => logoutAndGoHome(context),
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

/// System / Hell / Dunkel. Stored on the device by [ThemeModeProvider].
class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = context.textStyles;
    final theme = context.watch<ThemeModeProvider>();
    final compact = MediaQuery.sizeOf(context).width < 480;
    return BrovialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(l10n.accountAppearance, style: text.titleMedium)),
          Gap.h4,
          Text(l10n.accountAppearanceHint, style: text.bodyMedium?.copyWith(color: context.palette.textMuted)),
          Gap.h16,
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              key: const ValueKey('theme-mode'),
              showSelectedIcon: false,
              // Phones: labels only, so "System" never wraps.
              segments: [
                for (final (mode, icon, label) in [
                  (ThemeMode.system, Icons.brightness_auto_rounded, l10n.themeSystem),
                  (ThemeMode.light, Icons.light_mode_rounded, l10n.themeLight),
                  (ThemeMode.dark, Icons.dark_mode_rounded, l10n.themeDark),
                ])
                  ButtonSegment(value: mode, icon: compact ? null : Icon(icon), label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
              selected: {theme.mode},
              onSelectionChanged: (s) => theme.setMode(s.first),
            ),
          ),
        ],
      ),
    );
  }
}
