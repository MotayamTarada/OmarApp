import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'page_transitions.dart';

/// Material 3 themes for the Ocean Blue light palette and BROVIAL dark palette.
///
/// Both are built from one [BrovialPalette], so every component follows the
/// same rules: contrast-aware fills, page text from the palette,
/// visible focus rings for keyboard users, 48 px+ touch targets.
abstract final class AppTheme {
  static const double radius = AppRadius.lg;
  static const double buttonRadius = AppRadius.md;

  /// Minimum touch target height for buttons and inputs.
  static const double touchTarget = 52;

  static ThemeData light() => _build(Brightness.light, BrovialPalette.light);
  static ThemeData dark() => _build(Brightness.dark, BrovialPalette.dark);

  static ThemeData originalDesktop(Brightness brightness) => _build(
    brightness,
    brightness == Brightness.dark ? BrovialPalette.originalDark : BrovialPalette.originalLight,
  );

  static ColorScheme _scheme(Brightness brightness, BrovialPalette p) {
    final dark = brightness == Brightness.dark;
    return ColorScheme(
      brightness: brightness,
      primary: dark || p.accent == BrovialColors.originalYellow ? p.accent : p.ink,
      onPrimary: p.onAccent,
      primaryContainer: p.tone(StatusTone.accent).background,
      onPrimaryContainer: p.tone(StatusTone.accent).foreground,
      secondary: p.text,
      onSecondary: p.surface,
      secondaryContainer: p.surfaceMuted,
      onSecondaryContainer: p.text,
      tertiary: p.inkRaised,
      onTertiary: p.onInk,
      error: p.error,
      onError: dark ? const Color(0xFF601410) : BrovialColors.white,
      errorContainer: p.tone(StatusTone.danger).background,
      onErrorContainer: p.tone(StatusTone.danger).foreground,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.textMuted,
      surfaceContainerLowest: dark
          ? const Color(0xFF0F0F0F)
          : BrovialColors.white,
      surfaceContainerLow: p.surfaceSubtle,
      surfaceContainer: p.surfaceRaised,
      surfaceContainerHigh: p.surfaceMuted,
      surfaceContainerHighest: dark
          ? const Color(0xFF2C2C2C)
          : const Color(0xFFE6E6E2),
      outline: p.borderStrong,
      outlineVariant: p.border,
      inverseSurface: dark ? p.text : BrovialColors.black,
      onInverseSurface: dark ? BrovialColors.black : BrovialColors.white,
      inversePrimary: BrovialColors.highlight,
      shadow: Colors.black,
      scrim: Colors.black,
      surfaceTint: Colors.transparent,
    );
  }

  static ThemeData _build(Brightness brightness, BrovialPalette p) {
    final dark = brightness == Brightness.dark;
    final scheme = _scheme(brightness, p);
    final text = AppTypography.textTheme(p.text);

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(buttonRadius),
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.s24,
      vertical: 14,
    );
    const buttonMinSize = Size(64, touchTarget);
    final buttonText = text.labelLarge?.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.1,
    );

    // Keyboard focus: a 2 px ring in the focus color, on top of the hover overlay.
    BorderSide? focusSide(Set<WidgetState> states, [BorderSide? normal]) =>
        states.contains(WidgetState.focused)
        ? BorderSide(color: p.focus, width: 2.5)
        : normal;

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppTypography.fontFamily,
      textTheme: text,
      primaryTextTheme: AppTypography.textTheme(p.onInk),
      extensions: [p],
      scaffoldBackgroundColor: p.surface,
      canvasColor: p.surface,
      pageTransitionsTheme: brovialPageTransitionsTheme,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkRipple.splashFactory,
      focusColor: p.text.withValues(alpha: 0.10),
      hoverColor: p.text.withValues(alpha: 0.05),
      highlightColor: p.text.withValues(alpha: 0.06),
      iconTheme: IconThemeData(color: p.text, size: 24),
      appBarTheme: AppBarThemeData(
        backgroundColor: p.ink,
        foregroundColor: p.onInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: p.onInk),
        shape: dark ? Border(bottom: BorderSide(color: p.border)) : null,
      ),
      cardTheme: CardThemeData(
        color: p.surfaceRaised,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: p.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((s) {
            if (s.contains(WidgetState.disabled)) return p.surfaceMuted;
            if (s.contains(WidgetState.pressed)) {
              return p.accent == BrovialColors.originalYellow
                  ? const Color(0xFFEBB400)
                  : dark ? BrovialColors.highlightPressed : p.ink;
            }
            if (s.contains(WidgetState.hovered)) {
              return p.accent == BrovialColors.originalYellow
                  ? const Color(0xFFFFD02E)
                  : dark ? BrovialColors.highlightHover : p.inkRaised;
            }
            return p.accent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? p.textSubtle
                : p.onAccent,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          side: WidgetStateProperty.resolveWith((s) => focusSide(s)),
          minimumSize: const WidgetStatePropertyAll(buttonMinSize),
          padding: const WidgetStatePropertyAll(buttonPadding),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: WidgetStatePropertyAll(buttonText),
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? p.textSubtle : p.text,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.hovered)
                ? p.text.withValues(alpha: 0.05)
                : Colors.transparent,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => focusSide(
              s,
              BorderSide(
                color: s.contains(WidgetState.disabled) ? p.border : p.text,
                width: 1.5,
              ),
            ),
          ),
          minimumSize: const WidgetStatePropertyAll(buttonMinSize),
          padding: const WidgetStatePropertyAll(buttonPadding),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: WidgetStatePropertyAll(buttonText),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          // Page text color, never the yellow primary: yellow on white is unreadable.
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? p.textSubtle : p.text,
          ),
          side: WidgetStateProperty.resolveWith((s) => focusSide(s)),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.s12),
          ),
          shape: WidgetStatePropertyAll(buttonShape),
          textStyle: WidgetStatePropertyAll(
            text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          side: WidgetStateProperty.resolveWith((s) => focusSide(s)),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: p.surfaceSubtle,
        hoverColor: p.text.withValues(alpha: 0.03),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s16,
        ),
        border: border(p.border),
        enabledBorder: border(
          dark
              ? p.borderStrong.withValues(alpha: 0.6)
              : const Color(0xFFD6D6D1),
        ),
        focusedBorder: border(p.focus, 2),
        errorBorder: border(p.error),
        focusedErrorBorder: border(p.error, 2),
        disabledBorder: border(p.border),
        labelStyle: text.bodyLarge?.copyWith(color: p.textMuted),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (s) => TextStyle(
            color: s.contains(WidgetState.error) ? p.error : p.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        hintStyle: text.bodyLarge?.copyWith(color: p.textSubtle),
        helperStyle: text.bodySmall?.copyWith(color: p.textMuted),
        errorStyle: text.bodySmall?.copyWith(
          color: p.error,
          fontWeight: FontWeight.w500,
        ),
        prefixIconColor: p.textMuted,
        suffixIconColor: p.textMuted,
        errorMaxLines: 3,
        helperMaxLines: 3,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.text,
        selectionColor: p.accent.withValues(
          alpha: dark ? 0.35 : 0.45,
        ),
        selectionHandleColor: p.accent,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceRaised,
        selectedColor: p.accentSoft,
        checkmarkColor: p.onAccentSoft,
        disabledColor: p.surfaceSubtle,
        side: BorderSide(color: p.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        labelStyle: WidgetStateTextStyle.resolveWith(
          (s) => (text.labelLarge ?? const TextStyle()).copyWith(
            color: s.contains(WidgetState.selected)
                ? p.onAccentSoft
                : p.text,
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s8,
          vertical: AppSpacing.s8,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? p.text : null,
        ),
        checkColor: WidgetStatePropertyAll(p.surface),
        side: BorderSide(color: p.borderStrong, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.text : p.borderStrong,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? BrovialColors.black
              : p.borderStrong,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? BrovialColors.highlight
              : p.surfaceMuted,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? BrovialColors.highlight
              : p.borderStrong,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? BrovialColors.highlight
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) =>
                s.contains(WidgetState.selected) ? BrovialColors.black : p.text,
          ),
          side: WidgetStateProperty.resolveWith(
            (s) => focusSide(s, BorderSide(color: p.borderStrong)),
          ),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: dark ? BrovialColors.highlight : p.text,
        linearTrackColor: p.surfaceMuted,
        circularTrackColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark ? p.inkRaised : p.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: p.onInk),
        actionTextColor: BrovialColors.highlight,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyLarge?.copyWith(color: p.textMuted),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.borderStrong,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(color: p.border),
        ),
        textStyle: text.bodyLarge,
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(p.surfaceRaised),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
          ),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? p.inkRaised : p.ink,
          borderRadius: AppRadius.smAll,
        ),
        textStyle: text.bodySmall?.copyWith(color: p.onInk),
        waitDuration: const Duration(milliseconds: 400),
      ),
      dividerTheme: DividerThemeData(color: p.border, space: 1, thickness: 1),
      listTileTheme: ListTileThemeData(
        iconColor: p.textMuted,
        textColor: p.text,
        selectedColor: p.text,
        selectedTileColor: p.tone(StatusTone.accent).background,
        minVerticalPadding: AppSpacing.s12,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.surfaceSubtle,
        indicatorColor: p.accentSoft,
        selectedIconTheme: IconThemeData(color: p.onAccentSoft),
        unselectedIconTheme: IconThemeData(color: p.textMuted),
        selectedLabelTextStyle: text.labelLarge?.copyWith(
          color: p.text,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: text.labelLarge?.copyWith(color: p.textMuted),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.accentSoft,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? p.onAccentSoft
                : p.textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelMedium?.copyWith(
            color: s.contains(WidgetState.selected) ? p.text : p.textMuted,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
          ),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        // Black (light) / yellow (dark) indicator: a thin yellow line on white
        // would miss the 3:1 contrast for UI parts.
        indicatorColor: dark ? BrovialColors.highlight : p.text,
        labelColor: p.text,
        unselectedLabelColor: p.textMuted,
        labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.labelLarge,
        dividerColor: p.border,
        indicatorSize: TabBarIndicatorSize.label,
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(p.surfaceSubtle),
        headingTextStyle: text.labelLarge?.copyWith(
          color: p.textMuted,
          fontWeight: FontWeight.w700,
        ),
        dataTextStyle: text.bodyMedium,
        dataRowMinHeight: 52,
        dataRowMaxHeight: 72,
        dividerThickness: 1,
        dataRowColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.hovered)
              ? p.text.withValues(alpha: 0.04)
              : null,
        ),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: BrovialColors.highlight,
        textColor: BrovialColors.black,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(
          p.borderStrong.withValues(alpha: 0.6),
        ),
        radius: const Radius.circular(AppRadius.pill),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.ink,
        headerForegroundColor: p.onInk,
        todayBorder: BorderSide(color: p.text),
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? BrovialColors.black : null,
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? BrovialColors.highlight : null,
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: p.surfaceRaised,
        dialHandColor: BrovialColors.highlight,
        dialBackgroundColor: p.surfaceMuted,
        hourMinuteColor: p.surfaceMuted,
        dayPeriodColor: BrovialColors.highlight,
      ),
    );
  }
}
