import 'package:flutter/material.dart';

import '../company_info.dart';
import '../theme/app_colors.dart';

/// The Brovial GmbH logo (BV mark + „Brovial GmbH“).
///
/// Yellow/white version (`brovial_logo_on_dark_2026.png`) for the black app bar,
/// drawer and footer; yellow/black version (`brovial_logo_2026.png`) for light
/// backgrounds. Sources: `design/logo/*.svg`.
class BrovialLogo extends StatelessWidget {
  const BrovialLogo({super.key, this.onDark = true, this.size = 22});

  static const String assetOnDark = 'assets/images/brovial_logo_on_dark_2026.png';
  static const String assetOnLight = 'assets/images/brovial_logo_2026.png';

  /// Logo version for dark backgrounds.
  final bool onDark;

  /// Scale; the logo is `size * 2.2` pixels high (app bar: about 48).
  final double size;

  @override
  Widget build(BuildContext context) {
    final height = size * 2.2;
    return Semantics(
      label: CompanyInfo.name,
      image: true,
      excludeSemantics: true,
      child: Image.asset(
        onDark ? assetOnDark : assetOnLight,
        height: height,
        filterQuality: FilterQuality.medium,
        // Never an empty space where the logo should be.
        errorBuilder: (_, _, _) => Text(
          'Brovial',
          style: TextStyle(
            color: onDark ? BrovialColors.white : BrovialColors.black,
            fontWeight: FontWeight.w900,
            fontSize: size,
            height: 1,
          ),
        ),
      ),
    );
  }
}
