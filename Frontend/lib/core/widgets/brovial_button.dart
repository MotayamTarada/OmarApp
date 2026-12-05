import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

enum BrovialButtonVariant {
  /// Yellow fill, black label: the one main action of a screen.
  primary,

  /// Outlined in the text color: alternative actions.
  secondary,

  /// Text only: low-emphasis actions (cancel, "show more").
  ghost,

  /// Red fill: deleting, cancelling, deactivating (always behind a confirm dialog).
  destructive,

  /// Black fill, white label: the main action on a yellow band.
  inverse,
}

/// The app's button. Built on [FilledButton] / [OutlinedButton] /
/// [TextButton], so it takes the theme's focus ring, hover and press states
/// and stays findable by those types in tests.
///
/// [loading] shows a spinner, keeps the label (no layout jump) and ignores
/// taps; [expand] stretches the button to the available width.
class BrovialButton extends StatelessWidget {
  const BrovialButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = BrovialButtonVariant.primary,
    this.loading = false,
    this.expand = false,
  });

  const BrovialButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = false,
  }) : variant = BrovialButtonVariant.secondary;

  const BrovialButton.ghost({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = false,
  }) : variant = BrovialButtonVariant.ghost;

  const BrovialButton.destructive({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = false,
  }) : variant = BrovialButtonVariant.destructive;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final BrovialButtonVariant variant;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (Color? bg, Color? fg) = switch (variant) {
      BrovialButtonVariant.destructive => (p.error, context.colors.onError),
      BrovialButtonVariant.inverse => (BrovialColors.black, BrovialColors.white),
      _ => (null, null),
    };

    // While loading the button keeps its normal colors but takes no taps.
    final enabled = onPressed != null && !loading;
    ButtonStyle? style;
    if (bg != null) {
      style = ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled) && !loading) return p.surfaceMuted;
          if (s.contains(WidgetState.hovered) || s.contains(WidgetState.pressed)) {
            return Color.lerp(bg, fg, 0.12);
          }
          return bg;
        }),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) && !loading ? p.textSubtle : fg,
        ),
      );
    } else if (loading && variant == BrovialButtonVariant.primary) {
      style = const ButtonStyle(
        backgroundColor: WidgetStatePropertyAll(BrovialColors.yellow),
        foregroundColor: WidgetStatePropertyAll(BrovialColors.black),
      );
    } else if (loading) {
      style = ButtonStyle(foregroundColor: WidgetStatePropertyAll(p.text));
    }

    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          // The button's foreground color reaches its content through IconTheme.
          Builder(
            builder: (context) => SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: IconTheme.of(context).color),
            ),
          )
        else if (icon != null)
          Icon(icon, size: 20),
        if (loading || icon != null) Gap.w8,
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis, maxLines: 2, textAlign: TextAlign.center)),
      ],
    );

    final callback = enabled ? onPressed : null;
    final button = switch (variant) {
      BrovialButtonVariant.primary ||
      BrovialButtonVariant.destructive ||
      BrovialButtonVariant.inverse =>
        FilledButton(onPressed: callback, style: style, child: child),
      BrovialButtonVariant.secondary => OutlinedButton(onPressed: callback, style: style, child: child),
      BrovialButtonVariant.ghost => TextButton(onPressed: callback, style: style, child: child),
    };

    return Semantics(
      // Screen readers hear "busy" instead of a silent, unresponsive button.
      liveRegion: loading,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}
