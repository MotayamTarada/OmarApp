import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../company_info.dart';
import '../external_links.dart';
import '../l10n/l10n.dart';
import '../layout/breakpoints.dart';
import '../router/app_routes.dart';
import '../theme/app_radius.dart';
import '../theme/theme_context.dart';

class AppFooter extends StatelessWidget {
  const AppFooter({
    super.key,
    this.showCompanyDetails = false,
    this.showOnPhone = false,
  });

  final bool showCompanyDetails;
  final bool showOnPhone;

  @override
  Widget build(BuildContext context) {
    if (!showOnPhone && Breakpoints.isCompact(context)) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final denseLinks = Breakpoints.isExpanded(context);
    final p = context.palette;
    final linkColor = showCompanyDetails ? p.onInk : p.text;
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
            style: denseLinks ? TextButton.styleFrom(
              foregroundColor: linkColor,
              minimumSize: const Size(0, 28),
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 3),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ) : null,
            child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: linkColor)),
          ),
      ],
    );
    if (!showCompanyDetails) {
      return ContentWidth(verticalPadding: 16, child: legalLinks);
    }

    final german = Localizations.localeOf(context).languageCode == 'de';
    final text = context.textStyles;
    final detailStyle = text.bodyMedium?.copyWith(color: p.onInkMuted);
    return DecoratedBox(
      decoration: BoxDecoration(color: p.ink, borderRadius: AppRadius.xlAll),
      child: ContentWidth(
        verticalPadding: 28,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(CompanyInfo.name, style: text.titleLarge?.copyWith(color: p.onInk)),
                  const SizedBox(height: 8),
                  Text(CompanyInfo.street, style: detailStyle),
                  Text(CompanyInfo.zipCity, style: detailStyle),
                  const SizedBox(height: 3),
                  for (final (label, uri) in [
                    (CompanyInfo.email, CompanyInfo.emailUri),
                    (CompanyInfo.phone, CompanyInfo.phoneUri),
                  ])
                    TextButton(
                      onPressed: () => openContactLink(context, uri, label),
                      style: TextButton.styleFrom(
                        foregroundColor: p.onInk,
                        padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 3),
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                  Text(
                    german ? 'Montag bis Freitag · 08:00–19:00 Uhr' : 'Monday to Friday · 08:00–19:00',
                    style: detailStyle,
                  ),
                  const SizedBox(height: 4),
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
