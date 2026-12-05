import 'package:flutter/widgets.dart';

/// Durations and curves for hover, press and focus feedback (150–250 ms).
/// Use [AppMotion.of] so "reduce motion" (system setting) turns them off.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 250);
  static const Curve curve = Curves.easeOutCubic;

  /// True when the user asked the system to reduce animations.
  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [duration], or zero when animations are reduced.
  static Duration of(BuildContext context, [Duration duration = medium]) =>
      reduced(context) ? Duration.zero : duration;
}
