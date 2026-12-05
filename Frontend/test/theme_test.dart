import 'package:brovial/core/theme/app_colors.dart';
import 'package:brovial/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final theme = AppTheme.light();

  test('uses Material 3 with the brand colors', () {
    expect(theme.useMaterial3, isTrue);
    expect(BrovialColors.black, const Color(0xFF111111));
    expect(BrovialColors.yellow, const Color(0xFFFFC400));
    expect(theme.colorScheme.primary, BrovialColors.yellow);
    expect(theme.colorScheme.onPrimary, BrovialColors.black);
    expect(theme.colorScheme.surface, BrovialColors.white);
    expect(theme.appBarTheme.backgroundColor, BrovialColors.black);
  });

  test('buttons have large touch targets', () {
    final filled = theme.filledButtonTheme.style!;
    expect(filled.minimumSize!.resolve({})!.height, greaterThanOrEqualTo(48));
    expect(filled.backgroundColor!.resolve({}), BrovialColors.yellow);
    expect(filled.foregroundColor!.resolve({}), BrovialColors.black);
  });

  test('text buttons are black, never yellow on white', () {
    expect(
      theme.textButtonTheme.style!.foregroundColor!.resolve({}),
      BrovialColors.black,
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
