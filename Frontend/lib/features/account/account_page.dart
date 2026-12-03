import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/page_header.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../shell/app_shell.dart';

/// Profile of the signed-in user (from login or GET /auth/me) and logout.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink(); // router redirects

    final role = switch (user.role) {
      UserRole.customer => l10n.roleCustomer,
      UserRole.admin => l10n.roleAdmin,
      UserRole.employee => l10n.roleEmployee,
    };
    final rows = <(IconData, String, String?)>[
      (Icons.mail_outline, l10n.accountEmail, user.email),
      (Icons.phone_outlined, l10n.accountPhone, user.phone),
      (Icons.business_outlined, l10n.accountCompany, user.company),
      (Icons.place_outlined, l10n.accountAddress, user.address),
      (Icons.badge_outlined, l10n.accountRole, role),
    ];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.accountTitle, subtitle: user.fullName),
          ContentWidth(
            verticalPadding: 40,
            maxWidth: 720,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Column(
                    children: [
                      for (final (icon, label, value) in rows)
                        ListTile(
                          leading: Icon(icon, color: BrovialColors.black),
                          title: Text(label),
                          subtitle: Text(
                            value ?? l10n.accountNotProvided,
                            style: TextStyle(
                              color: value == null
                                  ? BrovialColors.grey500
                                  : BrovialColors.black,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () => logoutAndGoHome(context),
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(l10n.navLogout),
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
