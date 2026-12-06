import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_footer.dart';
import '../../core/widgets/brovial_button.dart';
import '../../core/widgets/brovial_card.dart';
import '../../core/widgets/section_header.dart';
import '../../models/project_location.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../services/postal_code_lookup.dart';
import '../catalog/widgets/service_grid.dart';
import '../catalog/widgets/service_icon.dart';
import '../contact/contact_section.dart';
import '../references/reference_pages.dart' show HomeReferencesSection;

part 'original_desktop_home.dart';

/// Start page: hero, how it works, services, trust, references, call to
/// action, footer.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _trustDetails = GlobalKey();

  @override
  Widget build(BuildContext context) {
    if (Breakpoints.isExpanded(context)) return const _OriginalDesktopHome();
    final compact = Breakpoints.isCompact(context);
    return LayoutBuilder(
      builder: (context, viewport) => SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: context.palette.ink,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: compact ? viewport.maxHeight : 0,
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Hero(),
                    Padding(padding: EdgeInsets.only(bottom: 16), child: _Steps()),
                  ],
                ),
              ),
            ),
            ColoredBox(
              key: const ValueKey('home-services-and-content'),
              color: context.palette.surface,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ContentWidth(
                    verticalPadding: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BrovialButton.secondary(
                          key: const ValueKey('home-services-action'),
                          label: context.l10n.navServices,
                          expand: true,
                          onPressed: () => context.go(AppRoutes.services),
                        ),
                        Gap.h12,
                        const ServiceGrid(compact: true),
                      ],
                    ),
                  ),
                  const HomeReferencesSection(),
                  _TrustStrip(onTap: () {
                    final target = _trustDetails.currentContext;
                    if (target != null) {
                      Scrollable.ensureVisible(
                        target,
                        duration: AppMotion.of(context, AppMotion.medium),
                      );
                    }
                  }),
                  KeyedSubtree(key: _trustDetails, child: const _TrustSection()),
                  const _CtaBanner(),
                  const AppFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _selectProjectLocation(BuildContext context) async {
  final selection = context.read<ProjectLocation>();
  final profile = context.read<AuthProvider>().user;
  final address = await showDialog<ProjectAddress>(
    context: context,
    builder: (_) => _ProjectLocationDialog(
      initial: selection.value ?? (street: profile?.street ?? '', zip: profile?.zip ?? '', city: profile?.city ?? ''),
    ),
  );
  if (context.mounted && address != null) {
    selection.value = address;
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  void _startRequest(BuildContext context) => context.go(AppRoutes.newRequest);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final location = context.watch<ProjectLocation>().value;
    final text = context.textStyles;
    final german = Localizations.localeOf(context).languageCode == 'de';
    final compact = Breakpoints.isCompact(context);
    final introduction = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: InkWell(
            onTap: () => _selectProjectLocation(context),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on_outlined, color: palette.accent, size: 20),
                  Gap.w8,
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(german ? 'Dein Standort' : 'Your location',
                            style: text.bodySmall?.copyWith(color: palette.onInkMuted)),
                        Text(location?.city ?? (german ? 'Standort auswählen' : 'Choose location'),
                            style: text.titleSmall?.copyWith(color: palette.onInk)),
                      ],
                    ),
                  ),
                  Gap.w8,
                  Icon(Icons.keyboard_arrow_down, size: 16, color: palette.onInk),
                ],
              ),
            ),
          ),
        ),
        Gap.h16,
        Text.rich(
          TextSpan(children: [
            TextSpan(text: german ? 'Handwerker\n' : 'Tradespeople\n'),
            TextSpan(text: german ? 'in deiner Nähe.' : 'near you.',
                style: TextStyle(color: palette.accent)),
          ]),
          style: text.displaySmall?.copyWith(
            fontSize: compact ? 36 : 48,
            height: 1.16,
            color: palette.onInk,
          ),
        ),
        Gap.h4,
        Text(german ? 'Alle Gewerke. Ein Ansprechpartner.' : 'Every trade. One point of contact.',
            style: text.bodyMedium?.copyWith(color: palette.onInkMuted)),
      ],
    );
    final actions = LayoutBuilder(
      builder: (context, constraints) {
        final cards = [
          _HomeAction(
            key: const ValueKey('home-start-request'),
            title: german ? 'Anfrage starten' : 'Start a request',
            subtitle: german ? 'Kostenloses Angebot erhalten' : 'Get a free quote',
            icon: Icons.description_outlined,
            onTap: () => _startRequest(context),
            highlighted: true,
          ),
          _HomeAction(
            key: const ValueKey('home-inspection-action'),
            title: german ? 'Besichtigung buchen' : 'Book an inspection',
            subtitle: german ? 'Kostenloser Termin vor Ort' : 'Free on-site appointment',
            icon: Icons.calendar_month_outlined,
            highlighted: true,
            onTap: () => context.go(context.read<AuthProvider>().isCustomer
                ? AppRoutes.standaloneInspection
                : AppRoutes.guestInspection),
          ),
          _HomeAction(
            key: const ValueKey('hero-our-work'),
            title: german ? 'Unsere Referenzen' : 'Our references',
            subtitle: german ? 'Entdecke unsere Projekte' : 'Explore our projects',
            icon: Icons.collections_outlined,
            onTap: () => context.go(AppRoutes.references),
          ),
        ];
        return ResponsiveGrid(
          columns: constraints.maxWidth >= 740 ? 3 : 1,
          spacing: 8,
          children: cards,
        );
      },
    );
    return ContentWidth(
      verticalPadding: compact ? 12 : 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [introduction, Gap.h16, actions],
      ),
    );
  }
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.highlighted = false,
    this.minimumHeight = 0,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool highlighted;
  final double minimumHeight;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final foreground = highlighted ? BrovialColors.black : p.onInk;
    final subtitleText = Text(
      subtitle,
      style: context.textStyles.bodySmall?.copyWith(
        color: highlighted ? foreground : p.onInkMuted,
      ),
    );
    return Material(
      color: highlighted ? p.accent : p.inkRaised,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minimumHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 22, color: foreground),
                Gap.w12,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(title, style: context.textStyles.titleSmall?.copyWith(
                      color: foreground, fontSize: minimumHeight > 0 ? 17 : null)),
                      Gap.h4,
                      subtitleText,
                    ],
                  ),
                ),
                Gap.w8,
                Icon(Icons.arrow_forward_rounded, size: 16, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectLocationDialog extends StatefulWidget {
  const _ProjectLocationDialog({required this.initial});

  final ProjectAddress initial;

  @override
  State<_ProjectLocationDialog> createState() => _ProjectLocationDialogState();
}

class _ProjectLocationDialogState extends State<_ProjectLocationDialog> {
  final _form = GlobalKey<FormState>();
  late final _zip = TextEditingController(text: widget.initial.zip);
  late final _city = TextEditingController(text: widget.initial.city);
  List<String> _places = const [];
  bool _lookingUp = false;
  bool _lookupFinished = false;
  int _revision = 0;

  Future<void> _onPostalCodeChanged(String postalCode) async {
    final revision = ++_revision;
    _city.clear();
    final valid = RegExp(r'^\d{5}$').hasMatch(postalCode);
    setState(() {
      _places = const [];
      _lookingUp = valid;
      _lookupFinished = false;
    });
    if (!valid) return;

    List<String> places;
    try {
      places = await context.read<PostalCodeLookup>()(postalCode);
    } on Exception {
      places = const [];
    }
    if (!mounted || revision != _revision) return;
    if (places.length == 1 && _city.text.trim().isEmpty) {
      _city.text = places.single;
    }
    setState(() {
      _places = places;
      _lookingUp = false;
      _lookupFinished = true;
    });
  }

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
      constraints: const BoxConstraints(maxWidth: 340),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      titlePadding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
      contentPadding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      title: Text(
        german ? 'Standort auswählen' : 'Choose location',
        style: context.textStyles.titleLarge,
      ),
      content: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _zip,
                decoration: InputDecoration(labelText: l10n.formFieldZip, counterText: ''),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                autofillHints: const [AutofillHints.postalCode],
                onChanged: _onPostalCodeChanged,
                maxLength: 5,
                validator: (value) => RegExp(r'^\d{5}$').hasMatch(value ?? '')
                    ? null
                    : (german ? 'Bitte fünf Ziffern eingeben.' : 'Enter five digits.'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _city,
                decoration: InputDecoration(
                  labelText: l10n.formFieldCity,
                  counterText: '',
                  helperText: !_lookupFinished
                      ? null
                      : (_places.isEmpty
                          ? (german ? 'Ort bitte manuell eingeben.' : 'Enter the city manually.')
                          : (german ? 'Ortsdaten: OpenPLZ' : 'Locality data: OpenPLZ')),
                  suffixIcon: _lookingUp
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                ),
                autofillHints: const [AutofillHints.addressCity],
                maxLength: 100,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? (german ? 'Bitte einen Ort eingeben.' : 'Enter a city.')
                    : null,
              ),
              if (_places.length > 1)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final place in _places)
                      ActionChip(label: Text(place), onPressed: () => _city.text = place),
                  ],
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
              final zip = _zip.text;
              final city = _city.text.trim();
              final samePlace = zip == widget.initial.zip &&
                  city.toLowerCase() == widget.initial.city.trim().toLowerCase();
              Navigator.pop(context, (
                street: samePlace ? widget.initial.street : '',
                zip: zip,
                city: city,
              ));
            }
          },
          child: Text(german ? 'Übernehmen' : 'Apply'),
        ),
      ],
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    final german = Localizations.localeOf(context).languageCode == 'de';
    final labels = german
        ? ['Anfrage stellen', 'Angebot erhalten', 'Termin buchen']
        : ['Send a request', 'Get a quote', 'Book a date'];
    final p = context.palette;
    return ContentWidth(
      verticalPadding: 12,
      child: FilledButton(
        key: const ValueKey('home-steps-action'),
        onPressed: () => context.go(AppRoutes.newRequest),
        style: FilledButton.styleFrom(
          backgroundColor: p.inkRaised,
          foregroundColor: p.onInk,
          padding: const EdgeInsets.all(14),
          side: BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              german ? 'In 3 Schritten zum Handwerker' : 'Find a tradesperson in 3 steps',
              textAlign: TextAlign.center,
              style: context.textStyles.titleLarge?.copyWith(fontSize: 20, color: p.onInk),
            ),
            Gap.h16,
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, label) in labels.indexed) ...[
                  if (index > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Icon(Icons.arrow_forward_rounded, size: 16, color: p.accent),
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: p.accent),
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${index + 1}',
                                style: context.textStyles.titleSmall?.copyWith(color: p.accent),
                              ),
                            ),
                          ),
                        ),
                        Gap.h8,
                        Text(label, textAlign: TextAlign.center,
                            style: context.textStyles.bodySmall?.copyWith(color: p.onInk)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final german = Localizations.localeOf(context).languageCode == 'de';
    final items = [
      (Icons.verified_user_outlined, german ? 'Verlässlich' : 'Reliable', null),
      (Icons.verified_outlined, german ? 'Professionell' : 'Professional', 11.0),
      (Icons.location_on_outlined, german ? 'Regional' : 'Local', null),
    ];
    return ContentWidth(
      verticalPadding: 16,
      child: FilledButton(
        key: const ValueKey('home-trust-action'),
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: context.palette.accentSoft,
          foregroundColor: context.palette.onAccentSoft,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          shape: const StadiumBorder(),
        ),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final (icon, label, fontSize) in items)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15),
                  const SizedBox(width: 4),
                  Text(label, style: context.textStyles.bodySmall?.copyWith(
                      color: context.palette.onAccentSoft, fontSize: fontSize)),
                ],
              ),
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

/// Compact dark band with an invitation to start a request.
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
        Semantics(header: true, child: Text(l10n.homeBannerTitle, style: text.headlineSmall?.copyWith(color: p.onInk))),
        Gap.h8,
        Text(l10n.homeBannerText, style: text.bodyMedium?.copyWith(color: p.onInkMuted, height: 1.5)),
      ],
    );
    final button = BrovialButton(
      label: l10n.homeCtaStartRequest,
      icon: Icons.arrow_forward_rounded,
      onPressed: () => context.go(AppRoutes.newRequest),
    );

    return ColoredBox(
      color: p.ink,
      child: ContentWidth(
        verticalPadding: wide ? AppSpacing.s24 : AppSpacing.s16,
        child: wide
            ? Row(children: [Expanded(child: copy), Gap.w32, button])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [copy, Gap.h12, button]),
      ),
    );
  }
}
