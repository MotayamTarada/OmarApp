import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Short access to the design tokens of the current theme:
/// `context.palette.textMuted`, `context.colors.primary`, `context.textStyles.titleLarge`.
extension BrovialThemeContext on BuildContext {
  BrovialPalette get palette => Theme.of(this).extension<BrovialPalette>() ?? BrovialPalette.light;
  Color get homeIntroSurface => isDark ? palette.inkRaised : BrovialColors.oceanIntro;
  Color get desktopHomeIntroSurface => isDark ? palette.ink : BrovialColors.oceanDesktopIntro;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get textStyles => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
