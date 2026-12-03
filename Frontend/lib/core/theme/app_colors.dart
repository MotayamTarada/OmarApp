import 'package:flutter/material.dart';

/// BROVIAL brand palette: black, yellow, white.
///
/// Contrast rules: yellow works as a fill behind black text or as an accent on
/// black. Never use yellow text or thin yellow lines on white (contrast 1.6:1).
abstract final class BrovialColors {
  static const Color black = Color(0xFF111111);
  static const Color yellow = Color(0xFFFFC400);
  static const Color white = Color(0xFFFFFFFF);

  static const Color yellowLight = Color(0xFFFFE8A3);
  static const Color graphite = Color(0xFF2A2A2A);
  static const Color grey50 = Color(0xFFF6F6F4);
  static const Color grey100 = Color(0xFFF0F0ED);
  static const Color grey200 = Color(0xFFE4E4E1);
  static const Color grey500 = Color(0xFF8A8A85);
  static const Color grey700 = Color(0xFF55554F);
  static const Color onDarkMuted = Color(0xFFBDBDB8);
  static const Color error = Color(0xFFB3261E);
}
