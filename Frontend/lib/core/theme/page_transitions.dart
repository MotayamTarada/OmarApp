import 'package:flutter/material.dart';

/// No page transition: a new page appears at once (no fade, no slide).
/// Used for routes pushed with Navigator; the app's own routes use
/// go_router's NoTransitionPage (see app_router.dart).
class InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const InstantPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      child;
}

/// [PageTransitionsTheme] without page animations on every platform.
const brovialPageTransitionsTheme = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: InstantPageTransitionsBuilder(),
    TargetPlatform.iOS: InstantPageTransitionsBuilder(),
    TargetPlatform.macOS: InstantPageTransitionsBuilder(),
    TargetPlatform.windows: InstantPageTransitionsBuilder(),
    TargetPlatform.linux: InstantPageTransitionsBuilder(),
    TargetPlatform.fuchsia: InstantPageTransitionsBuilder(),
  },
);
