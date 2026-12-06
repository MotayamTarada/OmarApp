import 'package:flutter/material.dart';

import '../company_info.dart';
import '../theme/theme_context.dart';

/// Ocean Blue BV mark with the product or company wordmark.
class BrovialLogo extends StatelessWidget {
  const BrovialLogo({
    super.key,
    this.onDark = true,
    this.size = 22,
    this.handwerk = false,
    this.original = false,
  });

  static const String originalMark = 'assets/images/brovial_logo_on_dark_2026.png';
  static const String oceanMark = 'assets/images/brovial_bv_ocean.png';

  final bool onDark;
  final double size;
  final bool handwerk;
  final bool original;

  @override
  Widget build(BuildContext context) {
    if (original) {
      return Image.asset(originalMark, height: size * 2.2, semanticLabel: CompanyInfo.name);
    }
    final p = context.palette;
    final foreground = onDark ? p.onInk : p.text;
    return Semantics(
      label: handwerk ? 'Brovial Handwerk' : CompanyInfo.name,
      image: true,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(oceanMark, width: size * 2.45, height: size * 1.4,
                color: onDark ? p.onInk : null),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Brovial', style: context.textStyles.titleLarge?.copyWith(
                    color: foreground, fontSize: size, height: 1.05, letterSpacing: 0)),
                const SizedBox(height: 3),
                Text(handwerk ? 'HANDWERK' : 'GMBH', style: TextStyle(
                    color: onDark ? p.onInkMuted : p.accent, fontSize: 8, letterSpacing: 2)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
