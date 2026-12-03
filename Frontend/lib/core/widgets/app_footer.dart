import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../company_info.dart';
import '../external_links.dart';
import '../l10n/l10n.dart';
import '../layout/breakpoints.dart';
import '../router/app_routes.dart';
import '../theme/app_colors.dart';
import 'brovial_logo.dart';

/// Black footer: logo, Brovial GmbH contact details, copyright, CHECK24 badge.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final small = Theme.of(context).textTheme.bodySmall;
    final muted = small?.copyWith(color: BrovialColors.onDarkMuted);
    final light = small?.copyWith(color: BrovialColors.white);

    return ColoredBox(
      color: BrovialColors.black,
      child: ContentWidth(
        verticalPadding: 32,
        // Full content width: logo + contact start at the left edge, legal
        // links + CHECK24 badge end at the right edge (as on www.brovial.de).
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 24,
            runSpacing: 20,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 20,
                runSpacing: 12,
                children: [
                  const BrovialLogo(size: 18),
                  Column(
                    key: const ValueKey('footer-contact'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(CompanyInfo.name, style: light?.copyWith(fontWeight: FontWeight.w700)),
                      Text(CompanyInfo.address, style: muted),
                      Text('${l10n.contactPhone}: ${CompanyInfo.phone}', style: muted),
                      Text('${l10n.contactEmail}: ${CompanyInfo.email}', style: muted),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () => context.go(AppRoutes.contact),
                    style: TextButton.styleFrom(foregroundColor: BrovialColors.yellow, padding: EdgeInsets.zero, minimumSize: const Size(0, 36)),
                    child: Text(l10n.contactTitle),
                  ),
                  Text(l10n.footerText(DateTime.now().year.toString()), style: muted),
                  const SizedBox(height: 6),
                  const _DeveloperCredit(),
                ],
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 24,
                runSpacing: 12,
                children: [
                  Column(
                    key: const ValueKey('footer-legal'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LegalLink(id: 'footer-imprint', label: l10n.footerImprint, path: AppRoutes.imprint),
                      _LegalLink(id: 'footer-privacy', label: l10n.footerPrivacy, path: AppRoutes.privacy),
                      _LegalLink(id: 'footer-terms', label: l10n.footerTerms, path: AppRoutes.terms),
                    ],
                  ),
                  const Check24Badge(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Underlined footer link to a legal page in the app.
class _LegalLink extends StatelessWidget {
  const _LegalLink({required this.id, required this.label, required this.path});

  final String id;
  final String label;
  final String path;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: BrovialColors.white,
          decoration: TextDecoration.underline,
          decorationColor: BrovialColors.white,
        );
    return Semantics(
      link: true,
      child: InkWell(
        key: ValueKey(id),
        onTap: () => context.go(path),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Text(label, style: style),
        ),
      ),
    );
  }
}

/// „Entwickelt von Motix Technologies“; the name opens the developer's website.
class _DeveloperCredit extends StatelessWidget {
  const _DeveloperCredit();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final small = Theme.of(context).textTheme.bodySmall;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${l10n.footerDevelopedBy} ', style: small?.copyWith(color: BrovialColors.onDarkMuted)),
        Semantics(
          link: true,
          label: l10n.footerDeveloperLink,
          excludeSemantics: true,
          child: InkWell(
            key: const ValueKey('footer-developer'),
            onTap: () => context.read<ExternalLinks>().open(Uri.parse(CompanyInfo.developerUrl)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(
                CompanyInfo.developerName,
                style: small?.copyWith(
                  color: BrovialColors.yellow,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  decorationColor: BrovialColors.yellow,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// „CHECK24 Profi seit 2025“ badge; opens Brovial's CHECK24 profile.
class Check24Badge extends StatelessWidget {
  const Check24Badge({super.key, this.height = 64});

  final double height;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.footerCheck24;
    return Tooltip(
      message: label,
      child: Semantics(
        link: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          key: const ValueKey('footer-check24'),
          borderRadius: BorderRadius.circular(8),
          onTap: () => context.read<ExternalLinks>().open(CompanyInfo.check24Uri),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Image.asset(CompanyInfo.check24BadgeAsset, height: height, filterQuality: FilterQuality.medium),
          ),
        ),
      ),
    );
  }
}
