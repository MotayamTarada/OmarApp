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
    expect(contrast(BrovialColors.grey700, BrovialColors.white), greaterThan(4.5));
    expect(contrast(BrovialColors.onDarkMuted, BrovialColors.black), greaterThan(4.5));
    // The pair the theme avoids on purpose:
    expect(contrast(BrovialColors.yellow, BrovialColors.white), lessThan(3));
  });
}
