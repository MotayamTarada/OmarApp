import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'page_transitions.dart';

/// Material 3 theme in BROVIAL black / yellow / white.
abstract final class AppTheme {
  static const double radius = 16;
  static const double buttonRadius = 12;

  /// Minimum touch target height for buttons and inputs.
  static const double touchTarget = 52;

  static const ColorScheme colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: BrovialColors.yellow,
    onPrimary: BrovialColors.black,
    primaryContainer: BrovialColors.yellowLight,
    onPrimaryContainer: BrovialColors.black,
    secondary: BrovialColors.black,
    onSecondary: BrovialColors.white,
    secondaryContainer: BrovialColors.graphite,
    onSecondaryContainer: BrovialColors.white,
    tertiary: BrovialColors.graphite,
    onTertiary: BrovialColors.white,
    error: BrovialColors.error,
    onError: BrovialColors.white,
    surface: BrovialColors.white,
    onSurface: BrovialColors.black,
    onSurfaceVariant: BrovialColors.grey700,
    surfaceContainerLowest: BrovialColors.white,
    surfaceContainerLow: BrovialColors.grey50,
    surfaceContainer: BrovialColors.grey100,
    surfaceContainerHigh: BrovialColors.grey100,
    surfaceContainerHighest: BrovialColors.grey200,
    outline: BrovialColors.grey500,
    outlineVariant: BrovialColors.grey200,
    inverseSurface: BrovialColors.black,
    onInverseSurface: BrovialColors.white,
    inversePrimary: BrovialColors.yellow,
    shadow: BrovialColors.black,
    scrim: BrovialColors.black,
    surfaceTint: Colors.transparent,
  );

  static ThemeData light() {
    final base = ThemeData(useMaterial3: true, colorScheme: colorScheme);
    final text = base.textTheme.apply(
      bodyColor: BrovialColors.black,
      displayColor: BrovialColors.black,
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(buttonRadius),
    );
    const buttonPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 14);
    const buttonMinSize = Size(64, touchTarget);
    final buttonText = text.labelLarge?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    );

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      scaffoldBackgroundColor: BrovialColors.white,
      pageTransitionsTheme: brovialPageTransitionsTheme,
      textTheme: text.copyWith(
        displayLarge: text.displayLarge?.copyWith(fontWeight: FontWeight.w800),
        displayMedium: text.displayMedium?.copyWith(
          fontWeight: FontWeight.w800,
          height: 1.05,
        ),
        displaySmall: text.displaySmall?.copyWith(
          fontWeight: FontWeight.w800,
          height: 1.1,
        ),
        headlineMedium:
            text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      appBarTheme: const AppBarThemeData(
        backgroundColor: BrovialColors.black,
        foregroundColor: BrovialColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: BrovialColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: BrovialColors.grey200),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: BrovialColors.yellow,
          foregroundColor: BrovialColors.black,
          disabledBackgroundColor: BrovialColors.grey200,
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: BrovialColors.black,
          side: const BorderSide(color: BrovialColors.black, width: 1.5),
          minimumSize: buttonMinSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          // Black, not the yellow primary: yellow text on white is unreadable.
          foregroundColor: BrovialColors.black,
          minimumSize: const Size(48, 48),
          shape: buttonShape,
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: BrovialColors.grey50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(BrovialColors.grey200),
        enabledBorder: border(BrovialColors.grey200),
        focusedBorder: border(BrovialColors.black, 2),
        errorBorder: border(BrovialColors.error),
        focusedErrorBorder: border(BrovialColors.error, 2),
        floatingLabelStyle: const TextStyle(color: BrovialColors.black),
        errorMaxLines: 3,
        helperMaxLines: 3,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: BrovialColors.black,
        selectionColor: BrovialColors.yellowLight,
        selectionHandleColor: BrovialColors.yellow,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: BrovialColors.grey100,
        // Selected choice/filter chips: yellow fill, black label and check.
        selectedColor: BrovialColors.yellow,
        checkmarkColor: BrovialColors.black,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        labelStyle: text.labelLarge?.copyWith(color: BrovialColors.black),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? BrovialColors.black : null,
        ),
        checkColor: const WidgetStatePropertyAll(BrovialColors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: BrovialColors.black,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: BrovialColors.black,
        contentTextStyle: text.bodyMedium?.copyWith(color: BrovialColors.white),
        actionTextColor: BrovialColors.yellow,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
      ),
      dividerTheme: const DividerThemeData(color: BrovialColors.grey200),
      drawerTheme: const DrawerThemeData(backgroundColor: BrovialColors.white),
    );
  }
}
