import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/external_links.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_footer.dart';
import 'legal_texts.dart';

/// The legal pages linked in the footer.
enum LegalPageKind { imprint, privacy, terms }

/// Impressum, Datenschutzerklärung or Terms and Conditions, as Brovial
/// supplied them. The privacy page holds the German and the English text
/// (the one in the app language first); the other texts exist in one
/// language only, which a short note says when the app shows the other one.
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, required this.kind});

  final LegalPageKind kind;

  List<LegalDocument> _documents(String language) => switch (kind) {
        LegalPageKind.imprint => const [imprintDe],
        LegalPageKind.terms => const [termsEn],
        LegalPageKind.privacy => language == 'en' ? const [privacyEn, privacyDe] : const [privacyDe, privacyEn],
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    final documents = _documents(language);
    final onlyOther = documents.every((d) => d.language != language);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ContentWidth(
            maxWidth: 880,
            verticalPadding: 40,
            child: SelectionArea(
              child: Column(
                key: ValueKey('legal-${kind.name}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (onlyOther) ...[
                    _LanguageNote(
                      text: documents.first.language == 'de' ? l10n.legalOnlyGerman : l10n.legalOnlyEnglish,
                    ),
                    const SizedBox(height: 24),
                  ],
                  for (final (i, document) in documents.indexed) ...[
                    if (i > 0) const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Divider(height: 1)),
                    for (final block in document.blocks) _LegalBlockView(block: block),
                  ],
                ],
              ),
            ),
          ),
          const AppFooter(),
        ],
      ),
    );
  }
}

class _LanguageNote extends StatelessWidget {
  const _LanguageNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('legal-language-note'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.palette.accentSoft,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.translate_rounded, size: 20, color: context.palette.onAccentSoft),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.palette.onAccentSoft))),
        ],
      ),
    );
  }
}

class _LegalBlockView extends StatelessWidget {
  const _LegalBlockView({required this.block});

  final LegalBlock block;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final body = text.bodyLarge?.copyWith(height: 1.6, color: context.palette.text);

    switch (block.kind) {
      case LegalBlockKind.title:
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(block.text, style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 12),
              Container(width: 64, height: 4, color: BrovialColors.highlight),
            ],
          ),
        );
      case LegalBlockKind.heading:
        return Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Semantics(
            header: true,
            child: Text(block.text, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          ),
        );
      case LegalBlockKind.subheading:
        return Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 4),
          child: Semantics(
            header: true,
            child: Text(block.text, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
        );
      case LegalBlockKind.paragraph:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(block.text, style: body),
        );
      case LegalBlockKind.lines:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(block.items.join('\n'), style: body),
        );
      case LegalBlockKind.bullets:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final item in block.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('•  ', style: body),
                      Expanded(child: Text(item, style: body)),
                    ],
                  ),
                ),
            ],
          ),
        );
      case LegalBlockKind.link:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Semantics(
            link: true,
            child: InkWell(
              onTap: () => context.read<ExternalLinks>().open(Uri.parse(block.text)),
              child: Text(
                block.text,
                style: body?.copyWith(
                  color: context.palette.text,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                  decorationColor: context.palette.text,
                ),
              ),
            ),
          ),
        );
    }
  }
}
