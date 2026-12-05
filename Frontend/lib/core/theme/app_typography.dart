import 'package:flutter/material.dart';

/// Type scale in Inter (bundled in assets/fonts, Latin incl. umlauts, ß, €).
///
/// display: hero titles · headline: page and section titles · title: card
/// titles, list items · body: running text · label: buttons, chips, meta.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  /// Tabular figures for amounts and tables, so digits line up.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(Color color) {
    TextStyle s(double size, FontWeight weight, double height, [double spacing = 0]) => TextStyle(
          fontFamily: fontFamily,
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: spacing,
          color: color,
        );

    return TextTheme(
      displayLarge: s(56, FontWeight.w800, 1.05, -1.5),
      displayMedium: s(44, FontWeight.w800, 1.08, -1.0),
      displaySmall: s(36, FontWeight.w800, 1.1, -0.6),
      headlineLarge: s(32, FontWeight.w800, 1.15, -0.5),
      headlineMedium: s(28, FontWeight.w700, 1.2, -0.4),
      headlineSmall: s(24, FontWeight.w700, 1.25, -0.2),
      titleLarge: s(20, FontWeight.w700, 1.3, -0.1),
      titleMedium: s(16, FontWeight.w600, 1.4),
      titleSmall: s(14, FontWeight.w600, 1.4),
      bodyLarge: s(16, FontWeight.w400, 1.55),
      bodyMedium: s(14, FontWeight.w400, 1.5),
      bodySmall: s(12, FontWeight.w400, 1.45, 0.1),
      labelLarge: s(14, FontWeight.w600, 1.25, 0.1),
      labelMedium: s(12, FontWeight.w600, 1.25, 0.2),
      labelSmall: s(11, FontWeight.w600, 1.25, 0.3),
    );
  }
}
