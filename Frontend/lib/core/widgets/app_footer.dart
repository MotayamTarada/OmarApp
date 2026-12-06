import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../company_info.dart';
import '../l10n/l10n.dart';
import '../layout/breakpoints.dart';
import '../router/app_routes.dart';
import '../theme/theme_context.dart';

class AppFooter extends StatelessWidget {
  const AppFooter({super.key, this.showCompanyDetails = false});

  final bool showCompanyDetails;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final links = [
      ('imprint', l10n.footerImprint, AppRoutes.imprint),
      ('privacy', l10n.footerPrivacy, AppRoutes.privacy),
      ('terms', l10n.footerTerms, AppRoutes.terms),
    ];
    final legalLinks = Wrap(
      key: const ValueKey('footer-legal'),
      alignment: showCompanyDetails ? WrapAlignment.end : WrapAlignment.center,
      spacing: 8,
      children: [
        for (final (id, label, route) in links)
          TextButton(
            key: ValueKey('footer-$id'),
            onPressed: () => context.go(route),
            child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: p.text)),
          ),
      ],
    );
    if (!showCompanyDetails) {
      return ContentWidth(verticalPadding: 16, child: legalLinks);
    }

    final german = Localizations.localeOf(context).languageCode == 'de';
    final text = context.textStyles;
    return ColoredBox(
      color: p.accentSoft,
      child: ContentWidth(
        verticalPadding: 28,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(CompanyInfo.name, style: text.titleLarge),
                  const SizedBox(height: 8),
                  const Text(CompanyInfo.street),
                  const Text(CompanyInfo.zipCity),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(german ? 'Öffnungszeiten' : 'Opening hours', style: text.titleMedium),
                  const SizedBox(height: 8),
                  Text(german ? 'Montag bis Freitag · 08:00–19:00 Uhr' : 'Monday to Friday · 08:00–19:00'),
                  const SizedBox(height: 8),
                  legalLinks,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
