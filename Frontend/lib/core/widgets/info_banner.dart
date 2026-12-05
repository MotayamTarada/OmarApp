import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

/// Inline message box. [isError] switches to the error colors; otherwise
/// [tone] (soft yellow by default). Announced to screen readers.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.isError = false,
    this.tone = StatusTone.accent,
  });

  final String message;
  final IconData icon;
  final bool isError;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.palette.tone(isError ? StatusTone.danger : tone);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(color: c.background, borderRadius: AppRadius.mdAll),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: c.foreground),
            Gap.w12,
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: c.foreground, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
