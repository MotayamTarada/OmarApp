import 'package:flutter/widgets.dart';

/// Responsive breakpoints (logical pixels), aligned with Material 3 window sizes.
abstract final class Breakpoints {
  /// Phones in portrait.
  static const double medium = 600;

  /// Tablets, small laptops. From here the app bar shows inline navigation.
  static const double expanded = 1024;

  /// Maximum width of page content on large screens.
  static const double maxContentWidth = 1200;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < medium;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expanded;

  /// Horizontal page padding for the given available width.
  static double pagePadding(double width) {
    if (width < medium) return 16;
    if (width < expanded) return 24;
    return 32;
  }
}

/// Centers [child] and limits it to [Breakpoints.maxContentWidth], with
/// responsive side padding. Use inside full-width section backgrounds.
class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.verticalPadding = 0,
    this.maxWidth = Breakpoints.maxContentWidth,
  });

  final Widget child;
  final double verticalPadding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Breakpoints.pagePadding(width),
            vertical: verticalPadding,
          ),
          child: child,
        ),
      ),
    );
  }
}
