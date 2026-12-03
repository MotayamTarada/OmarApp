import 'package:flutter/material.dart';

import '../layout/breakpoints.dart';
import '../theme/app_colors.dart';

/// Black title band at the top of inner pages.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final compact = Breakpoints.isCompact(context);
    return ColoredBox(
      color: BrovialColors.black,
      child: ContentWidth(
        verticalPadding: compact ? 28 : 44,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 16)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: (compact ? text.headlineSmall : text.headlineMedium)
                        ?.copyWith(color: BrovialColors.white),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      subtitle!,
                      style: text.bodyLarge
                          ?.copyWith(color: BrovialColors.onDarkMuted),
                    ),
                  ],
                  if (trailing != null) ...[
                    const SizedBox(height: 16),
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
