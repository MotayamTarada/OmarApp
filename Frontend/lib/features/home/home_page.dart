import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_footer.dart';
import '../../providers/catalog_provider.dart';
import '../catalog/widgets/service_grid.dart';
import '../catalog/widgets/service_icon.dart';
import '../contact/contact_section.dart';
import '../references/reference_pages.dart' show HomeReferencesSection;

/// Startseite: hero, how it works, service grid, references, call to action, contact.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_Hero(), _Steps(), _ServicesSection(), HomeReferencesSection(), _CtaBanner(), ContactSection(), AppFooter()],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= Breakpoints.expanded;
    final compact = width < Breakpoints.medium;

    // "Alle Gewerke.\nEine App.": last line in yellow.
    final titleLines = l10n.homeHeroTitle.split('\n');
    final titleStyle = (compact ? text.displaySmall : text.displayMedium)?.copyWith(color: BrovialColors.white);

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.homeHeroEyebrow.toUpperCase(),
          style: text.labelLarge?.copyWith(color: BrovialColors.yellow, letterSpacing: 1.6, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              children: [
                for (var i = 0; i < titleLines.length; i++)
                  TextSpan(
                    text: i < titleLines.length - 1 ? '${titleLines[i]}\n' : titleLines[i],
                    style: i == titleLines.length - 1 && titleLines.length > 1 ? const TextStyle(color: BrovialColors.yellow) : null,
                  ),
              ],
            ),
            style: titleStyle,
          ),
        ),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            l10n.homeHeroSubtitle,
            style: text.titleMedium?.copyWith(color: BrovialColors.onDarkMuted, fontWeight: FontWeight.w400, height: 1.5),
          ),
        ),
        const SizedBox(height: 32),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(onPressed: () => context.go(AppRoutes.newRequest), icon: const Icon(Icons.add_rounded), label: Text(l10n.homeCtaStartRequest)),
            OutlinedButton(
              onPressed: () => context.go(AppRoutes.services),
              style: OutlinedButton.styleFrom(
                foregroundColor: BrovialColors.white,
                side: const BorderSide(color: BrovialColors.white, width: 1.5),
              ),
              child: Text(l10n.homeCtaBrowseServices),
            ),
            OutlinedButton.icon(
              key: const ValueKey('hero-our-work'),
              onPressed: () => context.go(AppRoutes.references),
              style: OutlinedButton.styleFrom(
                foregroundColor: BrovialColors.yellow,
                side: const BorderSide(color: BrovialColors.yellow, width: 1.5),
              ),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(l10n.navReferences),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 20,
          runSpacing: 10,
          children: [
            for (final bullet in [l10n.homeHeroBullet1, l10n.homeHeroBullet2, l10n.homeHeroBullet3])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_rounded, color: BrovialColors.yellow, size: 20),
                  const SizedBox(width: 8),
                  // Flexible: long bullets wrap on narrow phones instead of overflowing.
                  Flexible(
                    child: Text(bullet, style: text.bodyMedium?.copyWith(color: BrovialColors.white)),
                  ),
                ],
              ),
          ],
        ),
      ],
    );

    return ColoredBox(
      color: BrovialColors.black,
      child: ContentWidth(
        verticalPadding: compact ? 40 : 72,
        child: wide
            ? Row(
                children: [
                  Expanded(flex: 6, child: copy),
                  const SizedBox(width: 48),
                  const Expanded(flex: 5, child: _HeroMosaic()),
                ],
              )
            : copy,
      ),
    );
  }
}

/// The first 9 services of the catalog as a tile mosaic (wide screens only):
/// icon and name, each tile opens its service. While the catalog loads (or
/// if it can't be loaded) decorative icons fill the grid.
class _HeroMosaic extends StatefulWidget {
  const _HeroMosaic();

  static const maxTiles = 9;

  static const _placeholderIcons = [
    Icons.electrical_services,
    Icons.grid_on,
    Icons.bathtub,
    Icons.construction,
    Icons.door_front_door,
    Icons.view_quilt,
    Icons.foundation,
    Icons.cleaning_services,
    Icons.yard,
  ];

  @override
  State<_HeroMosaic> createState() => _HeroMosaicState();
}

class _HeroMosaicState extends State<_HeroMosaic> {
  @override
  void initState() {
    super.initState();
    // Shares the catalog with the service grid further down: load() is a no-op
    // while it is already loading or loaded.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CatalogProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final services = context.watch<CatalogProvider>().services.take(_HeroMosaic.maxTiles).toList();
    final count = services.isEmpty ? _HeroMosaic._placeholderIcons.length : services.length;
    return AspectRatio(
      aspectRatio: 1,
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < count; i++)
            services.isEmpty
                ? ExcludeSemantics(
                    child: _MosaicTile(index: i, icon: _HeroMosaic._placeholderIcons[i]),
                  )
                : _MosaicTile(
                    key: ValueKey('hero-service-${services[i].id}'),
                    index: i,
                    icon: serviceIcon(services[i].icon),
                    label: services[i].name,
                    onTap: () => context.go(AppRoutes.service(services[i].id)),
                  ),
        ],
      ),
    );
  }
}

class _MosaicTile extends StatelessWidget {
  const _MosaicTile({super.key, required this.index, required this.icon, this.label, this.onTap});

  final int index;
  final IconData icon;
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final yellow = index.isEven;
    final foreground = yellow ? BrovialColors.black : BrovialColors.yellow;
    final tile = Material(
      color: yellow ? BrovialColors.yellow : BrovialColors.graphite,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: (yellow ? BrovialColors.black : BrovialColors.yellow).withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 44, color: foreground),
              if (label != null) ...[
                const SizedBox(height: 10),
                Text(
                  label!,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(color: foreground, fontWeight: FontWeight.w700, height: 1.2),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (label == null) return tile;
    return Semantics(link: true, child: tile);
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final steps = [
      (l10n.homeStep1Title, l10n.homeStep1Text, Icons.edit_note_rounded),
      (l10n.homeStep2Title, l10n.homeStep2Text, Icons.request_quote_outlined),
      (l10n.homeStep3Title, l10n.homeStep3Text, Icons.event_available_outlined),
    ];

    Widget step(int index) {
      final (title, body, icon) = steps[index];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: BrovialColors.yellow,
                foregroundColor: BrovialColors.black,
                child: Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 12),
              Icon(icon, color: BrovialColors.black),
            ],
          ),
          const SizedBox(height: 14),
          Text(title, style: text.titleLarge),
          const SizedBox(height: 6),
          Text(body, style: text.bodyLarge?.copyWith(color: BrovialColors.grey700)),
        ],
      );
    }

    return ContentWidth(
      verticalPadding: 56,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final row = constraints.maxWidth >= 760;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.homeStepsTitle, style: text.headlineMedium),
              const SizedBox(height: 28),
              if (row)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[if (i > 0) const SizedBox(width: 32), Expanded(child: step(i))],
                  ],
                )
              else
                for (var i = 0; i < steps.length; i++) ...[if (i > 0) const SizedBox(height: 28), step(i)],
            ],
          );
        },
      ),
    );
  }
}

class _ServicesSection extends StatelessWidget {
  const _ServicesSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return ColoredBox(
      color: BrovialColors.grey50,
      child: ContentWidth(
        verticalPadding: 56,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.homeServicesTitle, style: text.headlineMedium),
            const SizedBox(height: 8),
            Text(l10n.homeServicesSubtitle, style: text.bodyLarge?.copyWith(color: BrovialColors.grey700)),
            const SizedBox(height: 28),
            const ServiceGrid(),
          ],
        ),
      ),
    );
  }
}

class _CtaBanner extends StatelessWidget {
  const _CtaBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.homeBannerTitle, style: text.headlineSmall),
        const SizedBox(height: 8),
        Text(l10n.homeBannerText, style: text.bodyLarge),
      ],
    );
    final button = FilledButton.icon(
      onPressed: () => context.go(AppRoutes.newRequest),
      style: FilledButton.styleFrom(backgroundColor: BrovialColors.black, foregroundColor: BrovialColors.white),
      icon: const Icon(Icons.arrow_forward_rounded),
      label: Text(l10n.homeCtaStartRequest),
    );

    return ColoredBox(
      color: BrovialColors.yellow,
      child: ContentWidth(
        verticalPadding: 48,
        child: wide
            ? Row(
                children: [
                  Expanded(child: copy),
                  const SizedBox(width: 32),
                  button,
                ],
              )
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [copy, const SizedBox(height: 24), button]),
      ),
    );
  }
}
