import 'package:flutter/material.dart';

import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

/// Card with consistent padding, a soft shadow (light) or tonal surface
/// (dark), and – when [onTap] is set – hover lift, press feedback and a
/// visible keyboard focus ring.
class BrovialCard extends StatefulWidget {
  const BrovialCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = AppSpacing.card,
    this.selected = false,
    this.outlined = false,
    this.color,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  /// Yellow outline for a chosen card (e.g. a selected service).
  final bool selected;
  final bool outlined;
  final Color? color;

  /// Read instead of the card's text when it is a single link (rarely needed).
  final String? semanticLabel;

  @override
  State<BrovialCard> createState() => _BrovialCardState();
}

class _BrovialCardState extends State<BrovialCard> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final brightness = Theme.of(context).brightness;
    final interactive = widget.onTap != null;
    final lifted = interactive && (_hovered || _focused);
    final duration = AppMotion.of(context, AppMotion.fast);

    final defaultBorder = widget.outlined ? p.borderStrong : p.border;
    final borderColor = _focused
        ? p.focus
        : widget.selected
            ? p.text
            : (lifted && !widget.outlined ? p.borderStrong.withValues(alpha: 0.5) : defaultBorder);

    Widget content = Padding(padding: widget.padding, child: widget.child);
    if (interactive) {
      content = InkWell(
        onTap: widget.onTap,
        onHover: (v) => setState(() => _hovered = v),
        onFocusChange: (v) => setState(() => _focused = v),
        onHighlightChanged: (v) => setState(() => _pressed = v),
        borderRadius: AppRadius.lgAll,
        // The ring below shows focus; no grey focus wash on top of it.
        focusColor: Colors.transparent,
        child: content,
      );
    }

    final surface = lifted && context.isDark ? p.surfaceMuted : p.surfaceRaised;
    final card = AnimatedScale(
      scale: _pressed ? 0.985 : 1,
      duration: duration,
      curve: AppMotion.curve,
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.curve,
        decoration: BoxDecoration(
          color: widget.color ?? (widget.outlined ? Colors.transparent : surface),
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: borderColor, width: _focused || widget.selected ? 2 : 1),
          boxShadow: widget.outlined ? null : (lifted ? AppShadows.raised(brightness) : AppShadows.card(brightness)),
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.lgAll,
          clipBehavior: Clip.antiAlias,
          child: content,
        ),
      ),
    );

    if (widget.semanticLabel == null) return card;
    return Semantics(label: widget.semanticLabel, button: interactive, excludeSemantics: true, child: card);
  }
}
