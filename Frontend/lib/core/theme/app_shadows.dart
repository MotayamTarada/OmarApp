import 'package:flutter/material.dart';

/// Soft, low-opacity shadows for light mode. Dark mode uses tonal surfaces
/// (lighter = higher) and only a faint shadow for hovered cards.
abstract final class AppShadows {
  static const _ink = Color(0xFF111111);

  /// Resting card.
  static List<BoxShadow> card(Brightness brightness) => brightness == Brightness.dark
      ? const []
      : [
          BoxShadow(color: _ink.withValues(alpha: 0.04), blurRadius: 2, offset: const Offset(0, 1)),
          BoxShadow(color: _ink.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4)),
        ];

  /// Hovered or focused card, menus, the sticky bottom bar.
  static List<BoxShadow> raised(Brightness brightness) => brightness == Brightness.dark
      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 24, offset: const Offset(0, 8))]
      : [
          BoxShadow(color: _ink.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 2)),
          BoxShadow(color: _ink.withValues(alpha: 0.10), blurRadius: 28, offset: const Offset(0, 12)),
        ];
}
