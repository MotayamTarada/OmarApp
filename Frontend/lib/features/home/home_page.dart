import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_footer.dart';
import '../../core/widgets/brovial_button.dart';
import '../../core/widgets/brovial_card.dart';
import '../../core/widgets/section_header.dart';
import '../../providers/catalog_provider.dart';
import '../catalog/widgets/service_grid.dart';
import '../catalog/widgets/service_icon.dart';
import '../contact/contact_section.dart';
import '../references/reference_pages.dart' show HomeReferencesSection;

/// Start page: hero, how it works, services, trust, references, call to
/// action, contact, footer.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Hero(),
          _Steps(),
          _ServicesSection(),
          _TrustSection(),
          HomeReferencesSection(),
          _CtaBanner(),
          ContactSection(),
          AppFooter(),
        ],
      ),
    );
  }
}

/// Dark band with the promise, one primary action (start a request) and a
/// quiet link to the references. Wide screens add the service mosaic.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = context.textStyles;
    final p = context.palette;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= Breakpoints.expanded;
    final compact = width < Breakpoints.medium;

    final titleLines = l10n.homeHeroTitle.split('\n');
    final titleStyle = (compact ? text.displaySmall : text.displayMedium)?.copyWith(color: p.onInk);

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.homeHeroEyebrow.toUpperCase(),
          style: text.labelLarge?.copyWith(color: p.onInkMuted, letterSpacing: 1.6, fontWeight: FontWeight.w700),
        ),
        Gap.h16,
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              children: [
                for (var i = 0; i < titleLines.length; i++)
                  TextSpan(
                    text: i < titleLines.length - 1 ? '${titleLines[i]}\n' : titleLines[i],
                    style: i == titleLines.length - 1 && titleLines.length > 1 ? TextStyle(color: p.onInkMuted) : null,
                  ),
              ],
            ),
            style: titleStyle,
          ),
        ),
        Gap.h24,
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(l10n.homeHeroSubtitle, style: text.bodyLarge?.copyWith(color: p.onInkMuted, fontSize: compact ? 16 : 18, height: 1.55)),
        ),
        Gap.h32,
        Wrap(
          spacing: AppSpacing.s16,
          runSpacing: AppSpacing.s12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            BrovialButton(
              label: l10n.homeCtaStartRequest,
              icon: Icons.arrow_forward_rounded,
              onPressed: () => context.go(AppRoutes.newRequest),
            ),
            TextButton.icon(
              onPressed: () async {
                final location = await showDialog<({String zip, String city})>(
                  context: context,
                  builder: (_) => const _ProjectLocationDialog(),
                );
                if (context.mounted && location != null) {
                  context.go(AppRoutes.newRequest, extra: location);
                }
              },
              style: TextButton.styleFrom(foregroundColor: p.onInk),
              icon: const Icon(Icons.location_on_outlined),
              label: Text(Localizations.localeOf(context).languageCode == 'de'
                  ? 'Standort auswählen'
                  : 'Choose location'),
            ),
            TextButton.icon(
              key: const ValueKey('hero-our-work'),
              onPressed: () => context.go(AppRoutes.references),
              style: TextButton.styleFrom(foregroundColor: p.onInk),
              icon: const Icon(Icons.photo_library_rounded, size: 20),
              label: Text(l10n.navReferences),
            ),
          ],
        ),
        Gap.h32,
        Wrap(
          spacing: AppSpacing.s24,
          runSpacing: AppSpacing.s12,
          children: [
            for (final bullet in [l10n.homeHeroBullet1, l10n.homeHeroBullet2, l10n.homeHeroBullet3])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, color: p.onInkMuted, size: 20),
                  Gap.w8,
                  // Flexible: long bullets wrap on narrow phones instead of overflowing.
                  Flexible(child: Text(bullet, style: text.bodyMedium?.copyWith(color: p.onInk))),
                ],
              ),
          ],
        ),
      ],
    );

    return ColoredBox(
      color: p.ink,
      child: ContentWidth(
        verticalPadding: compact ? AppSpacing.s48 : 88,
        child: wide
            ? Row(
                children: [
                  Expanded(flex: 6, child: copy),
                  Gap.w48,
                  const Expanded(flex: 5, child: _HeroMosaic()),
                ],
              )
            : copy,
      ),
    );
  }
}

class _ProjectLocationDialog extends StatefulWidget {
  const _ProjectLocationDialog();

  @override
  State<_ProjectLocationDialog> createState() => _ProjectLocationDialogState();
}

class _ProjectLocationDialogState extends State<_ProjectLocationDialog> {
  final _form = GlobalKey<FormState>();
  final _zip = TextEditingController();
  final _city = TextEditingController();

  @override
  void dispose() {
    _zip.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    final l10n = context.l10n;
    final german = Localizations.localeOf(context).languageCode == 'de';
    return AlertDialog(
      scrollable: true,
      title: Text(german ? 'Standort auswählen' : 'Choose location'),
      content: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _zip,
                decoration: InputDecoration(labelText: l10n.formFieldZip),
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.postalCode],
                maxLength: 5,
                validator: (value) => RegExp(r'^\d{5}$').hasMatch(value ?? '')
                    ? null
                    : (german ? 'Bitte fünf Ziffern eingeben.' : 'Enter five digits.'),
              ),
              TextFormField(
                controller: _city,
                decoration: InputDecoration(labelText: l10n.formFieldCity),
                autofillHints: const [AutofillHints.addressCity],
                maxLength: 100,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? (german ? 'Bitte einen Ort eingeben.' : 'Enter a city.')
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(material.cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, (zip: _zip.text, city: _city.text.trim()));
            }
          },
          child: Text(l10n.homeCtaStartRequest),
        ),
      ],
    );
  }
}

/// The first 9 services as a tile mosaic (wide screens only): icon and name,
/// each tile opens its service. While the catalog loads (or if it can't be
/// loaded) decorative icons fill the grid.
class _HeroMosaic extends StatefulWidget {
  const _HeroMosaic();

  static const maxTiles = 9;

  static const _placeholderIcons = [
    'electrical_services',
    'grid_on',
    'bathtub',
    'construction',
    'door_front',
    'view_quilt',
    'foundation',
    'cleaning_services',
    'yard',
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
        mainAxisSpacing: AppSpacing.s12,
        crossAxisSpacing: AppSpacing.s12,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < count; i++)
            services.isEmpty
                ? ExcludeSemantics(child: _MosaicTile(icon: serviceIcon(_HeroMosaic._placeholderIcons[i])))
                : _MosaicTile(
                    key: ValueKey('hero-service-${services[i].id}'),
                    icon: serviceIcon(services[i].icon),
                    label: services[i].name,
                    onTap: () => context.go(AppRoutes.service(services[i].id)),
                  ),
        ],
      ),
    );
  }
}

class _MosaicTile extends StatefulWidget {
  const _MosaicTile({super.key, required this.icon, this.label, this.onTap});

  final IconData icon;
  final String? label;
  final VoidCallback? onTap;

  @override
  State<_MosaicTile> createState() => _MosaicTileState();
}

class _MosaicTileState extends State<_MosaicTile> {
  bool _active = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final duration = AppMotion.of(context, AppMotion.fast);
    final tile = AnimatedContainer(
      duration: duration,
      curve: AppMotion.curve,
      decoration: BoxDecoration(
        color: p.inkRaised,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: _active ? p.onInkMuted : Colors.transparent, width: 2),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.lgAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          onHover: (v) => setState(() => _active = v),
          onFocusChange: (v) => setState(() => _active = v),
          focusColor: Colors.transparent,
          hoverColor: Colors.white.withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: p.accentSoft, borderRadius: AppRadius.mdAll),
                  child: Icon(widget.icon, size: 28, color: p.onAccentSoft),
                ),
                if (widget.label != null) ...[
                  Gap.h12,
                  Text(
                    widget.label!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.titleSmall?.copyWith(color: p.onInk, height: 1.25),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (widget.label == null) return tile;
    return Semantics(link: true, child: tile);
  }
}

/// "So funktioniert's": three numbered steps, connected on wide screens.
class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compact = Breakpoints.isCompact(context);
    final steps = [
      (l10n.homeStep1Title, l10n.homeStep1Text, Icons.edit_note_rounded),
      (l10n.homeStep2Title, l10n.homeStep2Text, Icons.request_quote_rounded),
      (l10n.homeStep3Title, l10n.homeStep3Text, Icons.event_available_rounded),
    ];

    return ContentWidth(
      verticalPadding: AppSpacing.section(compact),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final row = constraints.maxWidth >= 760;
          final cards = [for (var i = 0; i < steps.length; i++) _StepCard(number: i + 1, title: steps[i].$1, body: steps[i].$2, icon: steps[i].$3)];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: l10n.homeStepsTitle, subtitle: l10n.homeStepsSubtitle),
              Gap.h32,
              if (row)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[if (i > 0) Gap.w16, Expanded(child: cards[i])],
                    ],
                  ),
                )
              else
                for (var i = 0; i < cards.length; i++) ...[if (i > 0) Gap.h16, cards[i]],
            ],
          );
        },
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.title, required this.body, required this.icon});

  final int number;
  final String title;
  final String body;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final p = context.palette;
    return BrovialCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: p.accentSoft, borderRadius: AppRadius.mdAll),
                child: Icon(icon, color: p.onAccentSoft, size: 26),
              ),
              const Spacer(),
              // Big step number as a quiet watermark; the title carries the meaning.
              ExcludeSemantics(
                child: Text(
                  number.toString().padLeft(2, '0'),
                  style: text.headlineLarge?.copyWith(color: p.border, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          Gap.h24,
          Semantics(
            label: '$number.',
            child: Text(title, style: text.titleLarge),
          ),
          Gap.h8,
          Text(body, style: text.bodyMedium?.copyWith(color: p.textMuted, height: 1.55)),
        ],
      ),
    );
  }
}

class _ServicesSection extends StatelessWidget {
  const _ServicesSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final compact = Breakpoints.isCompact(context);
    return ColoredBox(
      color: context.palette.surfaceSubtle,
      child: ContentWidth(
        verticalPadding: AppSpacing.section(compact),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: l10n.homeServicesTitle, subtitle: l10n.homeServicesSubtitle),
            Gap.h32,
            const ServiceGrid(),
          ],
        ),
      ),
    );
  }
}

/// Four promises that follow from how the app works (offer before work, one
/// contact, everything in one place, no location data).
class _TrustSection extends StatelessWidget {
  const _TrustSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = context.textStyles;
    final p = context.palette;
    final compact = Breakpoints.isCompact(context);
    final items = [
      (Icons.request_quote_rounded, l10n.homeTrust1Title, l10n.homeTrust1Text),
      (Icons.support_agent_rounded, l10n.homeTrust2Title, l10n.homeTrust2Text),
      (Icons.dashboard_rounded, l10n.homeTrust3Title, l10n.homeTrust3Text),
      (Icons.shield_rounded, l10n.homeTrust4Title, l10n.homeTrust4Text),
    ];

    Widget item((IconData, String, String) e) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: p.accentSoft, borderRadius: AppRadius.mdAll),
              child: Icon(e.$1, color: p.onAccentSoft, size: 24),
            ),
            Gap.w16,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.$2, style: text.titleMedium),
                  Gap.h4,
                  Text(e.$3, style: text.bodyMedium?.copyWith(color: p.textMuted, height: 1.55)),
                ],
              ),
            ),
          ],
        );

    return ContentWidth(
      key: const ValueKey('home-trust'),
      verticalPadding: AppSpacing.section(compact),
      child: LayoutBuilder(
        builder: (context, c) {
          final columns = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 560 ? 2 : 1);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(eyebrow: l10n.homeTrustEyebrow, title: l10n.homeTrustTitle),
              Gap.h32,
              ResponsiveGrid(columns: columns, spacing: AppSpacing.s32, children: [for (final e in items) item(e)]),
            ],
          );
        },
      ),
    );
  }
}

/// Yellow band: one more invitation to start a request (black button).
class _CtaBanner extends StatelessWidget {
  const _CtaBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = context.textStyles;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= Breakpoints.expanded;
    final p = context.palette;

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(l10n.homeBannerTitle, style: text.headlineMedium?.copyWith(color: p.onAccent))),
        Gap.h8,
        Text(l10n.homeBannerText, style: text.bodyLarge?.copyWith(color: p.onAccent, height: 1.5)),
      ],
    );
    final button = BrovialButton(
      label: l10n.homeCtaStartRequest,
      icon: Icons.arrow_forward_rounded,
      variant: BrovialButtonVariant.inverse,
      onPressed: () => context.go(AppRoutes.newRequest),
    );

    return ColoredBox(
      color: p.accent,
      child: ContentWidth(
        verticalPadding: width < Breakpoints.medium ? AppSpacing.s48 : AppSpacing.s64,
        child: wide
            ? Row(children: [Expanded(child: copy), Gap.w32, button])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [copy, Gap.h24, button]),
      ),
    );
  }
}
