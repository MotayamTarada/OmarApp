import 'package:flutter/material.dart';

import '../company_info.dart';
import '../theme/theme_context.dart';

/// BV mark alongside the Brovial wordmark.
class BrovialLogo extends StatelessWidget {
  const BrovialLogo({
    super.key,
    this.onDark = true,
    this.size = 22,
    this.handwerk = false,
  });

  static const String markAsset = 'assets/images/brovial_bv_gold.png';

  final bool onDark;
  final double size;
  final bool handwerk;

  @override
  Widget build(BuildContext context) {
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
            DecoratedBox(
              decoration: BoxDecoration(
                color: onDark ? Colors.transparent : p.ink,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: onDark ? EdgeInsets.zero : const EdgeInsets.all(4),
                child: Image.asset(
                  markAsset,
                  width: size * 2.45,
                  height: size * 1.4,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Brovial',
                  style: context.textStyles.titleLarge?.copyWith(
                    color: foreground,
                    fontSize: size,
                    height: 1.05,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  handwerk ? 'HANDWERK' : 'GMBH',
                  style: TextStyle(
                    color: handwerk && onDark ? p.accent : foreground,
                    fontSize: size * (handwerk ? 0.32 : 0.34),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
