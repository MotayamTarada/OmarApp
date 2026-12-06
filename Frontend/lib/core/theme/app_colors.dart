import 'package:flutter/material.dart';

/// Brovial Ocean Blue primitives. They look the same in light
/// and dark mode, so use them only where that is intended:
///
/// * light blue fills (buttons, icon tiles, the CTA band) with [black] content,
/// * the dark "ink" bands (app bar, page headers, hero, footer) with [white]
///   and [onDarkMuted] text.
///
/// Everything that sits on a page surface (text, borders, card and section
/// backgrounds, error text) takes its color from [BrovialPalette] via
/// `context.palette`, which switches with the theme.
///
/// Use the semantic palette to pair fills with readable foreground colors.
abstract final class BrovialColors {
  static const Color oceanPrimary = Color(0xFF153C65);
  static const Color oceanAccent = Color(0xFF2465A4);
  static const Color oceanBackground = Color(0xFFEDF4FC);
  static const Color oceanSelected = Color(0xFFDCE9F8);

  static const Color originalBlack = Color(0xFF111111);
  static const Color originalYellow = Color(0xFFFFC400);

  static const Color black = oceanPrimary;
  static const Color highlight = oceanSelected;
  static const Color white = Color(0xFFFFFFFF);

  /// Hover and pressed shades of the light blue fill.
  static const Color highlightHover = Color(0xFFE6EFFB);
  static const Color highlightPressed = Color(0xFFC9DEF3);

  /// Raised elements on the ink bands (hero tiles, inactive progress steps).
  static const Color graphite = Color(0xFF24476A);

  /// Secondary text on the ink bands (7.6:1 on black).
  static const Color onDarkMuted = Color(0xFFDCE9F8);
}

/// Colored tones for status chips, badges and banners. Every tone has a soft
/// background and a strong foreground that meet WCAG AA on each other.
enum StatusTone {
  neutral,
  info,

  /// Soft blue.
  accent,

  /// Light blue with navy text (same in both modes): needs attention.
  brand,
  success,
  warning,
  danger,
  progress,
  violet,
  ink,
}

/// Background / foreground of a [StatusTone].
@immutable
class ToneColors {
  const ToneColors(this.background, this.foreground);

  final Color background;
  final Color foreground;

  static ToneColors lerp(ToneColors a, ToneColors b, double t) => ToneColors(
        Color.lerp(a.background, b.background, t)!,
        Color.lerp(a.foreground, b.foreground, t)!,
      );
}

/// Semantic colors of one theme (light or dark). Read with `context.palette`.
@immutable
class BrovialPalette extends ThemeExtension<BrovialPalette> {
  const BrovialPalette({
    required this.text,
    required this.textMuted,
    required this.textSubtle,
    required this.border,
    required this.borderStrong,
    required this.surface,
    required this.surfaceSubtle,
    required this.surfaceMuted,
    required this.surfaceRaised,
    required this.ink,
    required this.inkRaised,
    required this.onInk,
    required this.onInkMuted,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.focus,
    required this.tones,
  });

  /// Main text and icons on page surfaces.
  final Color text;

  /// Secondary text (descriptions, meta lines). AA on every surface.
  final Color textMuted;

  /// Hints, placeholders, inactive icons. Still AA on [surface].
  final Color textSubtle;

  /// Card and divider lines.
  final Color border;

  /// Input outlines and other UI parts that need 3:1.
  final Color borderStrong;

  /// Page background.
  final Color surface;

  /// Alternate section background (e.g. the service grid on the start page).
  final Color surfaceSubtle;

  /// Chips, image placeholders, skeletons, table headers.
  final Color surfaceMuted;

  /// Cards, dialogs, sheets (one step above [surface] in dark mode).
  final Color surfaceRaised;

  /// Dark brand bands: app bar, page headers, hero, footer.
  final Color ink;

  /// Raised elements on [ink].
  final Color inkRaised;
  final Color onInk;
  final Color onInkMuted;

  /// Brand accent and the content on it.
  final Color accent;
  final Color onAccent;

  /// Strong semantic colors for text and icons on page surfaces.
  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  /// Keyboard focus ring.
  final Color focus;

  final Map<StatusTone, ToneColors> tones;

  ToneColors tone(StatusTone tone) => tones[tone]!;

  /// Soft blue (selected items, highlights) and the text on it.
  Color get accentSoft => tone(StatusTone.accent).background;
  Color get onAccentSoft => tone(StatusTone.accent).foreground;

  /// Soft red behind error messages, and the text on it.
  Color get errorSoft => tone(StatusTone.danger).background;
  Color get onErrorSoft => tone(StatusTone.danger).foreground;

  static const BrovialPalette light = BrovialPalette(
    text: BrovialColors.oceanPrimary,
    textMuted: Color(0xFF5C5C56),
    textSubtle: Color(0xFF6B6B65),
    border: Color(0xFFE3E3DF),
    borderStrong: Color(0xFF8A8A84),
    surface: BrovialColors.oceanBackground,
    surfaceSubtle: BrovialColors.oceanBackground,
    surfaceMuted: BrovialColors.oceanSelected,
    surfaceRaised: Color(0xFFFFFFFF),
    ink: BrovialColors.oceanPrimary,
    inkRaised: Color(0xFF204D7B),
    onInk: Color(0xFFFFFFFF),
    onInkMuted: BrovialColors.oceanSelected,
    accent: BrovialColors.oceanAccent,
    onAccent: BrovialColors.white,
    success: Color(0xFF1B7A3A),
    warning: Color(0xFF8A5300),
    error: Color(0xFFB3261E),
    info: Color(0xFF1D5FB0),
    focus: BrovialColors.oceanPrimary,
    tones: {
      StatusTone.neutral: ToneColors(Color(0xFFEFEFEB), Color(0xFF4D4D48)),
      StatusTone.info: ToneColors(Color(0xFFE6EFFB), Color(0xFF164A8A)),
      StatusTone.accent: ToneColors(BrovialColors.oceanSelected, BrovialColors.oceanPrimary),
      StatusTone.brand: ToneColors(BrovialColors.oceanAccent, BrovialColors.white),
      StatusTone.success: ToneColors(Color(0xFFE4F4E9), Color(0xFF145C2B)),
      StatusTone.warning: ToneColors(Color(0xFFFFF0D9), Color(0xFF6B4000)),
      StatusTone.danger: ToneColors(Color(0xFFFCE9E7), Color(0xFF8C1D18)),
      StatusTone.progress: ToneColors(Color(0xFFFFE9D9), Color(0xFF8A3E00)),
      StatusTone.violet: ToneColors(Color(0xFFF0EAFB), Color(0xFF5B3A9E)),
      StatusTone.ink: ToneColors(Color(0xFF111111), Color(0xFFFFFFFF)),
    },
  );

  static const BrovialPalette dark = BrovialPalette(
    text: Color(0xFFF3F3F0),
    textMuted: Color(0xFFB4B4AD),
    textSubtle: Color(0xFF9A9A93),
    border: Color(0xFF2E2E2B),
    borderStrong: Color(0xFF90A2B6),
    surface: Color(0xFF10243A),
    surfaceSubtle: Color(0xFF152C44),
    surfaceMuted: Color(0xFF203950),
    surfaceRaised: Color(0xFF1A334D),
    ink: Color(0xFF10243A),
    inkRaised: Color(0xFF24476A),
    onInk: Color(0xFFFFFFFF),
    onInkMuted: Color(0xFFBDBDB8),
    accent: BrovialColors.highlight,
    onAccent: BrovialColors.black,
    success: Color(0xFF6FD08C),
    warning: Color(0xFFF2B866),
    error: Color(0xFFF2B8B5),
    info: Color(0xFF8FB8F0),
    focus: BrovialColors.highlight,
    tones: {
      StatusTone.neutral: ToneColors(Color(0xFF262624), Color(0xFFC8C8C2)),
      StatusTone.info: ToneColors(Color(0xFF0F2847), Color(0xFFB5D0F7)),
      StatusTone.accent: ToneColors(Color(0xFF223D59), Color(0xFFDCE9F8)),
      StatusTone.brand: ToneColors(BrovialColors.highlight, BrovialColors.black),
      StatusTone.success: ToneColors(Color(0xFF11331D), Color(0xFF9BE3B0)),
      StatusTone.warning: ToneColors(Color(0xFF3A2706), Color(0xFFF7CE8D)),
      StatusTone.danger: ToneColors(Color(0xFF4A1714), Color(0xFFFFD0CC)),
      StatusTone.progress: ToneColors(Color(0xFF3D2210), Color(0xFFFFC09A)),
      StatusTone.violet: ToneColors(Color(0xFF2A1F45), Color(0xFFCDB8F5)),
      StatusTone.ink: ToneColors(Color(0xFFF3F3F0), Color(0xFF111111)),
    },
  );

  static const BrovialPalette originalLight = BrovialPalette(
    text: Color(0xFF111111),
    textMuted: Color(0xFF5C5C56),
    textSubtle: Color(0xFF6B6B65),
    border: Color(0xFFE3E3DF),
    borderStrong: Color(0xFF8A8A84),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF7F7F4),
    surfaceMuted: Color(0xFFEFEFEB),
    surfaceRaised: Color(0xFFFFFFFF),
    ink: Color(0xFF111111),
    inkRaised: Color(0xFF2A2A2A),
    onInk: Color(0xFFFFFFFF),
    onInkMuted: Color(0xFFC2C2BC),
    accent: BrovialColors.originalYellow,
    onAccent: BrovialColors.originalBlack,
    success: Color(0xFF1B7A3A),
    warning: Color(0xFF8A5300),
    error: Color(0xFFB3261E),
    info: Color(0xFF1D5FB0),
    focus: Color(0xFF111111),
    tones: {
      StatusTone.neutral: ToneColors(Color(0xFFEFEFEB), Color(0xFF4D4D48)),
      StatusTone.info: ToneColors(Color(0xFFE6EFFB), Color(0xFF164A8A)),
      StatusTone.accent: ToneColors(Color(0xFFFFF3C4), Color(0xFF111111)),
      StatusTone.brand: ToneColors(BrovialColors.originalYellow, BrovialColors.originalBlack),
      StatusTone.success: ToneColors(Color(0xFFE4F4E9), Color(0xFF145C2B)),
      StatusTone.warning: ToneColors(Color(0xFFFFF0D9), Color(0xFF6B4000)),
      StatusTone.danger: ToneColors(Color(0xFFFCE9E7), Color(0xFF8C1D18)),
      StatusTone.progress: ToneColors(Color(0xFFFFE9D9), Color(0xFF8A3E00)),
      StatusTone.violet: ToneColors(Color(0xFFF0EAFB), Color(0xFF5B3A9E)),
      StatusTone.ink: ToneColors(Color(0xFF111111), Color(0xFFFFFFFF)),
    },
  );

  static const BrovialPalette originalDark = BrovialPalette(
    text: Color(0xFFF3F3F0),
    textMuted: Color(0xFFB4B4AD),
    textSubtle: Color(0xFF9A9A93),
    border: Color(0xFF2E2E2B),
    borderStrong: Color(0xFF77776F),
    surface: Color(0xFF141414),
    surfaceSubtle: Color(0xFF191919),
    surfaceMuted: Color(0xFF262626),
    surfaceRaised: Color(0xFF1C1C1C),
    ink: Color(0xFF0B0B0B),
    inkRaised: Color(0xFF232323),
    onInk: Color(0xFFFFFFFF),
    onInkMuted: Color(0xFFBDBDB8),
    accent: BrovialColors.originalYellow,
    onAccent: BrovialColors.originalBlack,
    success: Color(0xFF6FD08C),
    warning: Color(0xFFF2B866),
    error: Color(0xFFF2B8B5),
    info: Color(0xFF8FB8F0),
    focus: BrovialColors.originalYellow,
    tones: {
      StatusTone.neutral: ToneColors(Color(0xFF262624), Color(0xFFC8C8C2)),
      StatusTone.info: ToneColors(Color(0xFF0F2847), Color(0xFFB5D0F7)),
      StatusTone.accent: ToneColors(Color(0xFF3A2F05), Color(0xFFFFE08A)),
      StatusTone.brand: ToneColors(BrovialColors.originalYellow, BrovialColors.originalBlack),
      StatusTone.success: ToneColors(Color(0xFF11331D), Color(0xFF9BE3B0)),
      StatusTone.warning: ToneColors(Color(0xFF3A2706), Color(0xFFF7CE8D)),
      StatusTone.danger: ToneColors(Color(0xFF4A1714), Color(0xFFFFD0CC)),
      StatusTone.progress: ToneColors(Color(0xFF3D2210), Color(0xFFFFC09A)),
      StatusTone.violet: ToneColors(Color(0xFF2A1F45), Color(0xFFCDB8F5)),
      StatusTone.ink: ToneColors(Color(0xFFF3F3F0), Color(0xFF111111)),
    },
  );

  @override
  BrovialPalette copyWith({Color? text, Color? textMuted, Color? surface}) => BrovialPalette(
        text: text ?? this.text,
        textMuted: textMuted ?? this.textMuted,
        textSubtle: textSubtle,
        border: border,
        borderStrong: borderStrong,
        surface: surface ?? this.surface,
        surfaceSubtle: surfaceSubtle,
        surfaceMuted: surfaceMuted,
        surfaceRaised: surfaceRaised,
        ink: ink,
        inkRaised: inkRaised,
        onInk: onInk,
        onInkMuted: onInkMuted,
        accent: accent,
        onAccent: onAccent,
        success: success,
        warning: warning,
        error: error,
        info: info,
        focus: focus,
        tones: tones,
      );

  @override
  BrovialPalette lerp(BrovialPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return BrovialPalette(
      text: c(text, other.text),
      textMuted: c(textMuted, other.textMuted),
      textSubtle: c(textSubtle, other.textSubtle),
      border: c(border, other.border),
      borderStrong: c(borderStrong, other.borderStrong),
      surface: c(surface, other.surface),
      surfaceSubtle: c(surfaceSubtle, other.surfaceSubtle),
      surfaceMuted: c(surfaceMuted, other.surfaceMuted),
      surfaceRaised: c(surfaceRaised, other.surfaceRaised),
      ink: c(ink, other.ink),
      inkRaised: c(inkRaised, other.inkRaised),
      onInk: c(onInk, other.onInk),
      onInkMuted: c(onInkMuted, other.onInkMuted),
      accent: c(accent, other.accent),
      onAccent: c(onAccent, other.onAccent),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      error: c(error, other.error),
      info: c(info, other.info),
      focus: c(focus, other.focus),
      tones: {for (final t2 in StatusTone.values) t2: ToneColors.lerp(tone(t2), other.tone(t2), t)},
    );
  }
}
