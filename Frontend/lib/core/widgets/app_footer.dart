import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/l10n.dart';
import '../layout/breakpoints.dart';
import '../router/app_routes.dart';
import '../theme/theme_context.dart';

class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final links = [
      ('imprint', l10n.footerImprint, AppRoutes.imprint),
      ('privacy', l10n.footerPrivacy, AppRoutes.privacy),
      ('terms', l10n.footerTerms, AppRoutes.terms),
    ];
    return ContentWidth(
      verticalPadding: 16,
      child: Wrap(
        key: const ValueKey('footer-legal'),
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          for (final (id, label, route) in links)
            TextButton(
              key: ValueKey('footer-$id'),
              onPressed: () => context.go(route),
              child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: p.text)),
            ),
        ],
      ),
    );
  }
}
