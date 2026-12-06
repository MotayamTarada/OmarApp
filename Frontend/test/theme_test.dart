import 'package:brovial/core/theme/app_colors.dart';
import 'package:brovial/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final theme = AppTheme.light();

  test('uses Material 3 with the brand colors', () {
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.primary, const Color(0xFF153C65));
    expect(theme.colorScheme.onPrimary, Colors.white);
    expect(theme.colorScheme.surface, const Color(0xFFEDF4FC));
    expect(theme.colorScheme.primaryContainer, const Color(0xFFDCE9F8));
    expect(theme.cardTheme.color, Colors.white);
    expect(theme.appBarTheme.backgroundColor, const Color(0xFF153C65));
  });

  test('buttons have large touch targets', () {
    final filled = theme.filledButtonTheme.style!;
    expect(filled.minimumSize!.resolve({})!.height, greaterThanOrEqualTo(48));
    expect(filled.backgroundColor!.resolve({}), const Color(0xFF2465A4));
    expect(filled.foregroundColor!.resolve({}), Colors.white);
  });

  test('text buttons use the Ocean Blue primary', () {
    expect(
      theme.textButtonTheme.style!.foregroundColor!.resolve({}),
      BrovialColors.oceanPrimary,
    );
  });

  test('brand color pairs meet WCAG AA contrast (4.5:1)', () {
    double contrast(Color a, Color b) {
      final la = a.computeLuminance();
      final lb = b.computeLuminance();
      final (hi, lo) = la > lb ? (la, lb) : (lb, la);
      return (hi + 0.05) / (lo + 0.05);
    }

    expect(contrast(BrovialColors.black, BrovialColors.yellow), greaterThan(4.5));
    expect(contrast(BrovialColors.white, BrovialColors.black), greaterThan(4.5));
    expect(contrast(BrovialColors.onDarkMuted, BrovialColors.black), greaterThan(4.5));
    // The pair the theme avoids on purpose:
    expect(contrast(BrovialColors.yellow, BrovialColors.white), lessThan(3));
  });

  double ratio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final (hi, lo) = la > lb ? (la, lb) : (lb, la);
    return (hi + 0.05) / (lo + 0.05);
  }

  for (final (name, p) in [('light', BrovialPalette.light), ('dark', BrovialPalette.dark)]) {
    test('$name palette: text and tones meet WCAG AA', () {
      for (final bg in [p.surface, p.surfaceSubtle, p.surfaceRaised]) {
        expect(ratio(p.text, bg), greaterThan(4.5));
        expect(ratio(p.textMuted, bg), greaterThan(4.5));
        expect(ratio(p.textSubtle, bg), greaterThan(4.5));
        expect(ratio(p.error, bg), greaterThan(4.5));
        expect(ratio(p.borderStrong, bg), greaterThan(3));
      }
      expect(ratio(p.onInk, p.ink), greaterThan(4.5));
      expect(ratio(p.onInkMuted, p.ink), greaterThan(4.5));
      expect(ratio(p.onAccent, p.accent), greaterThan(4.5));
      for (final t in StatusTone.values) {
        final c = p.tone(t);
        expect(ratio(c.foreground, c.background), greaterThan(4.5), reason: '$name $t');
      }
    });
  }

  test('dark theme keeps the brand yellow and black app bar', () {
    final dark = AppTheme.dark();
    expect(dark.brightness, Brightness.dark);
    expect(dark.colorScheme.primary, BrovialColors.yellow);
    expect(dark.colorScheme.onPrimary, BrovialColors.black);
    expect(dark.extension<BrovialPalette>(), BrovialPalette.dark);
    expect(theme.extension<BrovialPalette>(), BrovialPalette.light);
    expect(dark.textTheme.bodyMedium!.fontFamily, 'Inter');
  });
}
