import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

/// Small rounded status label: always text (and optionally an icon), so
/// color is never the only carrier of meaning. Colors come from the tone and
/// meet WCAG AA in light and dark mode.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.tone = StatusTone.neutral, this.icon, this.dense = false});

  final String label;
  final StatusTone tone;
  final IconData? icon;

  /// Smaller padding for tables and list rows.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.palette.tone(tone);
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(color: c.foreground, fontWeight: FontWeight.w700);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? AppSpacing.s8 : 10, vertical: dense ? 2 : AppSpacing.s4),
      decoration: BoxDecoration(color: c.background, borderRadius: AppRadius.pillAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: c.foreground), Gap.w4],
          Flexible(child: Text(label, style: style, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
