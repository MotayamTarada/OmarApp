import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/company_info.dart';
import '../../core/external_links.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_footer.dart';
import '../../core/widgets/brovial_card.dart';
import '../../core/widgets/section_header.dart';

/// „Kontaktieren Sie uns“: phone, location and email of Brovial GmbH.
/// Each entry opens the phone app, the map or the mail app.
class ContactSection extends StatelessWidget {
  const ContactSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final entries = [
      (const ValueKey('contact-phone'), Icons.call_rounded, l10n.contactPhone, CompanyInfo.phone, CompanyInfo.phoneUri),
      (const ValueKey('contact-location'), Icons.location_on_rounded, l10n.contactLocation, CompanyInfo.address, CompanyInfo.mapsUri),
      (const ValueKey('contact-email'), Icons.mail_rounded, l10n.contactEmail, CompanyInfo.email, CompanyInfo.emailUri),
    ];

    return ContentWidth(
      key: const ValueKey('contact-section'),
      verticalPadding: AppSpacing.section(Breakpoints.isCompact(context)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final intro = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(title: l10n.contactTitle, subtitle: l10n.contactText),
              Gap.h16,
              Text(CompanyInfo.name, style: text.titleMedium),
            ],
          );
          final tiles = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (key, icon, label, value, uri) in entries) ...[
                if (key != entries.first.$1) const SizedBox(height: 12),
                _ContactTile(key: key, icon: icon, label: label, value: value, uri: uri),
              ],
            ],
          );
          return wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: intro),
                    const SizedBox(width: 48),
                    Expanded(child: tiles),
                  ],
                )
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [intro, const SizedBox(height: 28), tiles]);
        },
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({super.key, required this.icon, required this.label, required this.value, required this.uri});

  final IconData icon;
  final String label;
  final String value;
  final Uri uri;

  Future<void> _open(BuildContext context) async {
    final links = context.read<ExternalLinks>();
    final messenger = ScaffoldMessenger.of(context);
    final copied = context.l10n.contactCopied(value);
    if (await links.open(uri)) return;
    // No phone/mail/maps app (e.g. desktop browser): copy instead.
    await Clipboard.setData(ClipboardData(text: value));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(copied)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      link: true,
      child: BrovialCard(
        onTap: () => _open(context),
        padding: AppSpacing.cardCompact,
        child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(color: BrovialColors.yellow, borderRadius: AppRadius.mdAll),
                child: Icon(icon, color: BrovialColors.black),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(value, style: text.bodyLarge?.copyWith(color: context.palette.textMuted)),
                  ],
                ),
              ),
              Icon(Icons.open_in_new_rounded, size: 20, color: context.palette.textMuted),
            ],
          ),
      ),
    );
  }
}

/// /kontakt
class ContactPage extends StatelessWidget {
  const ContactPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [ContactSection(), AppFooter()],
      ),
    );
  }
}
