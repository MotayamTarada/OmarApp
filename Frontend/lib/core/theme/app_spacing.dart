import 'package:flutter/widgets.dart';

/// 8 px spacing grid (with 4 and 12 as half steps). Use these instead of
/// literal numbers for paddings and gaps.
abstract final class AppSpacing {
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s48 = 48;
  static const double s64 = 64;

  /// Inner padding of cards.
  static const EdgeInsets card = EdgeInsets.all(s24);
  static const EdgeInsets cardCompact = EdgeInsets.all(s16);

  /// Vertical padding of page sections (start page bands).
  static double section(bool compact) => compact ? s48 : s64;
}

/// Gaps for rows and columns: `Gap.h16`, `Gap.w8` …
abstract final class Gap {
  static const SizedBox h4 = SizedBox(height: AppSpacing.s4);
  static const SizedBox h8 = SizedBox(height: AppSpacing.s8);
  static const SizedBox h12 = SizedBox(height: AppSpacing.s12);
  static const SizedBox h16 = SizedBox(height: AppSpacing.s16);
  static const SizedBox h24 = SizedBox(height: AppSpacing.s24);
  static const SizedBox h32 = SizedBox(height: AppSpacing.s32);
  static const SizedBox h48 = SizedBox(height: AppSpacing.s48);
  static const SizedBox w4 = SizedBox(width: AppSpacing.s4);
  static const SizedBox w8 = SizedBox(width: AppSpacing.s8);
  static const SizedBox w12 = SizedBox(width: AppSpacing.s12);
  static const SizedBox w16 = SizedBox(width: AppSpacing.s16);
  static const SizedBox w24 = SizedBox(width: AppSpacing.s24);
  static const SizedBox w32 = SizedBox(width: AppSpacing.s32);
  static const SizedBox w48 = SizedBox(width: AppSpacing.s48);
}
