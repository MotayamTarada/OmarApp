import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../company_info.dart';
import '../external_links.dart';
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
    final legalLinks = Column(
      key: const ValueKey('footer-legal'),
      crossAxisAlignment: showCompanyDetails ? CrossAxisAlignment.end : CrossAxisAlignment.center,
      children: [
        for (final (id, label, route) in links)
          TextButton(
            key: ValueKey('footer-$id'),
            onPressed: () => context.go(route),
            child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: p.onInk)),
          ),
      ],
    );
    if (!showCompanyDetails) {
      return ColoredBox(
        color: p.ink,
        child: ContentWidth(verticalPadding: 16, child: legalLinks),
      );
    }

    final german = Localizations.localeOf(context).languageCode == 'de';
    final text = context.textStyles;
    return ColoredBox(
      color: p.ink,
      child: ContentWidth(
        verticalPadding: 28,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: p.onInk),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(CompanyInfo.name, style: text.titleLarge?.copyWith(color: p.onInk)),
                    const SizedBox(height: 8),
                    const Text(CompanyInfo.street),
                    const Text(CompanyInfo.zipCity),
                    const SizedBox(height: 8),
                    for (final (label, uri) in [
                      (CompanyInfo.email, CompanyInfo.emailUri),
                      (CompanyInfo.phone, CompanyInfo.phoneUri),
                    ])
                      TextButton(
                        onPressed: () => openContactLink(context, uri, label),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 6),
                          minimumSize: const Size(0, 40),
                          foregroundColor: p.onInk,
                          alignment: AlignmentDirectional.centerStart,
                        ),
                        child: Text(label),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(german ? 'Öffnungszeiten' : 'Opening hours', style: text.titleMedium?.copyWith(color: p.onInk)),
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
      ),
    );
  }
}
