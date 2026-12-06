import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

/// Visible "Noch nicht angebunden" marker for UI whose backend endpoint does
/// not exist yet. Every use is paired with a `// TODO(backend): ...` comment.
///
/// Styled as a deliberate "coming soon" tag: dashed-looking outline, plug
/// icon, muted text. It reads as planned, not broken.
class NotYetConnectedBadge extends StatelessWidget {
  const NotYetConnectedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final tone = context.palette.tone(StatusTone.violet);
    return Tooltip(
      message: context.l10n.notConnectedText,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: AppSpacing.s4),
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: tone.foreground.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.power_off_rounded, size: 14, color: tone.foreground),
            Gap.w4,
            // Flexible: wraps instead of overflowing in narrow cards.
            Flexible(
              child: Text(
                context.l10n.notConnectedBadge,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(color: tone.foreground, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Older name, used by existing screens and tests.
typedef NotConnectedBadge = NotYetConnectedBadge;
