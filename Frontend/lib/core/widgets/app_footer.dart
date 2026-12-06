import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../company_info.dart';
import '../external_links.dart';
import '../l10n/l10n.dart';
import '../layout/breakpoints.dart';
import '../router/app_routes.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';
import 'brovial_logo.dart';

/// Ocean Blue footer with the brand and Brovial GmbH contact details,
/// page links, legal links with the CHECK24 badge, then copyright and the
/// developer credit.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final text = context.textStyles;
    final muted = text.bodyMedium?.copyWith(color: p.textMuted, height: 1.6);

    final brand = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrovialLogo(size: 18, onDark: false),
        Gap.h16,
        Column(
          key: const ValueKey('footer-contact'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(CompanyInfo.name, style: text.titleSmall?.copyWith(color: p.text)),
            Gap.h4,
            for (final (label, value, uri) in [
              (CompanyInfo.address, CompanyInfo.address, CompanyInfo.mapsUri),
              ('${l10n.contactPhone}: ${CompanyInfo.phone}', CompanyInfo.phone, CompanyInfo.phoneUri),
              ('${l10n.contactEmail}: ${CompanyInfo.email}', CompanyInfo.email, CompanyInfo.emailUri),
            ])
              Semantics(
                link: true,
                child: InkWell(
                  borderRadius: AppRadius.smAll,
                  onTap: () => openContactLink(context, uri, value),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: 1,
                      child: Text(label, style: muted?.copyWith(color: p.accent)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );

    final explore = _LinkColumn(
      title: l10n.footerExplore,
      links: [
        _FooterLink(id: 'footer-services', label: l10n.navServices, path: AppRoutes.services),
        _FooterLink(id: 'footer-references', label: l10n.navReferences, path: AppRoutes.references),
        _FooterLink(id: 'footer-contact-link', label: l10n.navContact, path: AppRoutes.contact),
      ],
    );

    // Legal links and the badge stay together on one row.
    final legal = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LinkColumn(
          key: const ValueKey('footer-legal'),
          title: l10n.footerLegal,
          links: [
            _FooterLink(id: 'footer-imprint', label: l10n.footerImprint, path: AppRoutes.imprint),
            _FooterLink(id: 'footer-privacy', label: l10n.footerPrivacy, path: AppRoutes.privacy),
            _FooterLink(id: 'footer-terms', label: l10n.footerTerms, path: AppRoutes.terms),
          ],
        ),
        Gap.w24,
        const Check24Badge(),
      ],
    );

    final bottom = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.s24,
      runSpacing: AppSpacing.s8,
      children: [
        Text(l10n.footerText(DateTime.now().year.toString()), style: text.bodySmall?.copyWith(color: p.textMuted)),
        const _DeveloperCredit(),
      ],
    );

    return ColoredBox(
      color: p.surface,
      child: ContentWidth(
        verticalPadding: AppSpacing.s48,
        child: LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 900;
            final top = wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: Align(alignment: Alignment.topLeft, child: brand)),
                      Expanded(flex: 3, child: explore),
                      legal,
                    ],
                  )
                : Wrap(
                    spacing: AppSpacing.s48,
                    runSpacing: AppSpacing.s32,
                    children: [
                      SizedBox(width: double.infinity, child: brand),
                      explore,
                      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: legal),
                    ],
                  );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                top,
                Gap.h32,
                Divider(height: 1, color: p.text.withValues(alpha: 0.14)),
                Gap.h24,
                bottom,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LinkColumn extends StatelessWidget {
  const _LinkColumn({super.key, required this.title, required this.links});

  final String title;
  final List<Widget> links;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            title.toUpperCase(),
            style: context.textStyles.labelMedium?.copyWith(color: p.textMuted, letterSpacing: 1.2, fontWeight: FontWeight.w700),
          ),
        ),
        Gap.h4,
        ...links,
      ],
    );
  }
}

/// Footer link to a page in the app; 48 px high so it is easy to tap.
class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.id, required this.label, required this.path});

  final String id;
  final String label;
  final String path;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      link: true,
      child: InkWell(
        key: ValueKey(id),
        onTap: () => context.go(path),
        borderRadius: AppRadius.smAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Text(
              label,
              style: context.textStyles.bodyMedium?.copyWith(
                color: p.text,
                decoration: TextDecoration.underline,
                decorationColor: p.text.withValues(alpha: 0.4),
              ),
            ),
          ),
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
    final small = context.textStyles.bodySmall;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${l10n.footerDevelopedBy} ', style: small?.copyWith(color: context.palette.textMuted)),
        Semantics(
          link: true,
          label: l10n.footerDeveloperLink,
          excludeSemantics: true,
          child: InkWell(
            key: const ValueKey('footer-developer'),
            onTap: () => context.read<ExternalLinks>().open(Uri.parse(CompanyInfo.developerUrl)),
            borderRadius: AppRadius.smAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
              child: Text(
                CompanyInfo.developerName,
                style: small?.copyWith(
                  color: context.palette.accent,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                  decorationColor: context.palette.accent,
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
          borderRadius: AppRadius.smAll,
          onTap: () => context.read<ExternalLinks>().open(CompanyInfo.check24Uri),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: Image.asset(CompanyInfo.check24BadgeAsset, height: height, filterQuality: FilterQuality.medium),
          ),
        ),
      ),
    );
  }
}
