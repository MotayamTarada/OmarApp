import 'package:flutter/material.dart';

import '../layout/breakpoints.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

/// Title of a page section: optional eyebrow, title, subtitle, and an action
/// on the right (below the text on phones).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.action,
    this.large = true,
  });

  final String title;
  final String? subtitle;

  /// Short uppercase label above the title.
  final String? eyebrow;
  final Widget? action;

  /// headlineMedium (sections of the start page) or titleLarge (inside pages).
  final bool large;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final p = context.palette;
    final compact = Breakpoints.isCompact(context);

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (eyebrow != null) ...[
          Text(
            eyebrow!.toUpperCase(),
            style: text.labelMedium?.copyWith(color: p.textMuted, letterSpacing: 1.4, fontWeight: FontWeight.w700),
          ),
          Gap.h8,
        ],
        Semantics(
          header: true,
          child: Text(title, style: large ? (compact ? text.headlineSmall : text.headlineMedium) : text.titleLarge),
        ),
        if (subtitle != null) ...[
          Gap.h8,
          Text(subtitle!, style: text.bodyLarge?.copyWith(color: p.textMuted)),
        ],
      ],
    );

    if (action == null) return copy;
    if (compact) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [copy, Gap.h16, action!]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [Expanded(child: copy), Gap.w24, action!],
    );
  }
}
