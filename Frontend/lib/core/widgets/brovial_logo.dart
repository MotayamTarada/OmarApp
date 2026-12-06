import 'package:flutter/material.dart';

import '../company_info.dart';
import '../theme/theme_context.dart';

/// The original Brovial GmbH logo, paired with the Handwerk label in the app.
class BrovialLogo extends StatelessWidget {
  const BrovialLogo({
    super.key,
    this.onDark = true,
    this.size = 22,
    this.handwerk = false,
  });

  static const String assetOnDark = 'assets/images/brovial_logo_on_dark_2026.png';
  static const String assetOnLight = 'assets/images/brovial_logo_2026.png';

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
            Image.asset(
              onDark ? assetOnDark : assetOnLight,
              height: size * 1.65,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => Text(
                'Brovial',
                style: TextStyle(color: foreground, fontSize: size, fontWeight: FontWeight.w800),
              ),
            ),
            if (handwerk) ...[
              const SizedBox(width: 10),
              Text(
                'HANDWERK',
                style: TextStyle(
                  color: foreground,
                  fontSize: size * 0.39,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
