part of 'home_page.dart';

class _OriginalDesktopHome extends StatelessWidget {
  const _OriginalDesktopHome({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: context.palette.ink,
            child: const _OriginalHero(),
          ),
          ColoredBox(
            color: context.palette.surfaceMuted,
            child: const _OriginalSteps(),
          ),
          const _OriginalServicesSection(),
          const _TrustSection(),
          const HomeReferencesSection(),
          const _CtaBanner(),
          const ContactSection(),
          const AppFooter(showCompanyDetails: true),
        ],
      ),
    );
  }
}

/// Desktop introduction with the original mosaic and two direct actions.
class _OriginalHero extends StatelessWidget {
  const _OriginalHero();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = context.textStyles;
    final p = context.palette;
    final german = Localizations.localeOf(context).languageCode == 'de';
    final titleLines = l10n.homeHeroTitle.split('\n');

    return ContentWidth(
      verticalPadding: 56,
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.homeHeroEyebrow.toUpperCase(),
                    style: text.labelLarge?.copyWith(color: p.accent, letterSpacing: 1.6, fontWeight: FontWeight.w700)),
                Gap.h16,
                Semantics(
                  header: true,
                  child: Text.rich(
                    TextSpan(children: [
                      for (final (index, line) in titleLines.indexed)
                        TextSpan(
                          text: index == 0 ? '$line\n' : line,
                          style: index == 0 ? null : TextStyle(color: p.accent),
                        ),
                    ]),
                    style: text.displayMedium?.copyWith(color: p.onInk, fontSize: 48),
                  ),
                ),
                Gap.h16,
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Text(l10n.homeHeroSubtitle,
                      style: text.bodyLarge?.copyWith(color: p.onInkMuted, height: 1.55)),
                ),
                Gap.h24,
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _HomeAction(
                        key: const ValueKey('home-start-request'),
                        title: l10n.homeCtaStartRequest,
                        subtitle: german ? 'Kostenloses Angebot erhalten' : 'Get a free quote',
                        icon: Icons.description_outlined,
                        highlight: BrovialColors.lightYellow,
                        minimumHeight: 78,
                        onTap: () => context.go(AppRoutes.newRequest),
                      ),
                      Gap.h12,
                      _HomeAction(
                        key: const ValueKey('desktop-inspection-action'),
                        title: german ? 'Besichtigung buchen' : 'Book an inspection',
                        subtitle: german ? 'Kostenloser Termin vor Ort' : 'Free on-site appointment',
                        icon: Icons.calendar_month_outlined,
                        highlight: BrovialColors.lightYellow,
                        minimumHeight: 78,
                        onTap: () => context.go(context.read<AuthProvider>().isCustomer
                            ? AppRoutes.standaloneInspection
                            : AppRoutes.guestInspection),
                      ),
                    ],
                  ),
                ),
                Gap.h12,
                TextButton.icon(
                  onPressed: () => _selectProjectLocation(context),
                  style: TextButton.styleFrom(foregroundColor: p.onInk),
                  icon: const Icon(Icons.location_on_outlined, size: 20),
                  label: Text(german ? 'Standort auswählen' : 'Choose location'),
                ),
                Gap.h16,
                Wrap(
                  spacing: AppSpacing.s16,
                  runSpacing: AppSpacing.s8,
                  children: [
                    for (final bullet in [l10n.homeHeroBullet1, l10n.homeHeroBullet2, l10n.homeHeroBullet3])
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_outline, color: p.accent, size: 18),
                          Gap.w8,
                          Flexible(child: Text(bullet, style: text.bodyMedium?.copyWith(color: p.onInk))),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          Gap.w48,
          const Expanded(flex: 5, child: _OriginalHeroMosaic()),
        ],
      ),
    );
  }
}

/// The first 9 services as a tile mosaic (wide screens only): icon and name,
/// each tile opens its service. While the catalog loads (or if it can't be
/// loaded) decorative icons fill the grid.
class _OriginalHeroMosaic extends StatefulWidget {
  const _OriginalHeroMosaic();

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
    'handyman',
  ];

  @override
  State<_OriginalHeroMosaic> createState() => _OriginalHeroMosaicState();
}

class _OriginalHeroMosaicState extends State<_OriginalHeroMosaic> {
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
    final services = context.watch<CatalogProvider>().services.take(_OriginalHeroMosaic.maxTiles).toList();
    final count = services.isEmpty ? _OriginalHeroMosaic._placeholderIcons.length : services.length;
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
                ? ExcludeSemantics(child: _OriginalMosaicTile(icon: serviceIcon(_OriginalHeroMosaic._placeholderIcons[i])))
                : _OriginalMosaicTile(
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

class _OriginalMosaicTile extends StatefulWidget {
  const _OriginalMosaicTile({super.key, required this.icon, this.label, this.onTap});

  final IconData icon;
  final String? label;
  final VoidCallback? onTap;

  @override
  State<_OriginalMosaicTile> createState() => _OriginalMosaicTileState();
}

class _OriginalMosaicTileState extends State<_OriginalMosaicTile> {
  bool _active = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final duration = AppMotion.of(context, AppMotion.fast);
    final tile = AnimatedContainer(
      duration: duration,
      curve: AppMotion.curve,
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: _active ? p.accent : p.onInkMuted.withValues(alpha: 0.65),
          width: _active ? 2 : 1,
        ),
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
                  decoration: BoxDecoration(color: p.accent, borderRadius: AppRadius.mdAll),
                  child: Icon(widget.icon, size: 28, color: p.onAccent),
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
class _OriginalSteps extends StatelessWidget {
  const _OriginalSteps();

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
          final cards = [for (var i = 0; i < steps.length; i++) _OriginalStepCard(number: i + 1, title: steps[i].$1, body: steps[i].$2, icon: steps[i].$3)];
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

class _OriginalStepCard extends StatelessWidget {
  const _OriginalStepCard({required this.number, required this.title, required this.body, required this.icon});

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

class _OriginalServicesSection extends StatelessWidget {
  const _OriginalServicesSection();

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
