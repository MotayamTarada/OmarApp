import 'package:flutter/material.dart';

import '../layout/breakpoints.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

/// Compact header shared by inner pages.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onDark = false,
    this.squareCorners = false,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool onDark;
  final bool squareCorners;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.palette;
    final compact = Breakpoints.isCompact(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onDark ? p.ink : p.surface,
        borderRadius: onDark && !squareCorners ? AppRadius.xlAll : null,
      ),
      child: ContentWidth(
        verticalPadding: compact ? AppSpacing.s24 : AppSpacing.s32,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leading != null) ...[leading!, Gap.w16],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: (compact ? text.headlineSmall : text.headlineLarge)?.copyWith(color: onDark ? p.onInk : p.text),
                    ),
                  ),
                  if (subtitle != null) ...[
                    Gap.h8,
                    Text(subtitle!, style: text.bodyLarge?.copyWith(color: onDark ? p.onInkMuted : p.textMuted)),
                  ],
                  if (trailing != null) ...[
                    Gap.h16,
                    trailing!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
