import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';

/// Visible "Noch nicht angebunden" marker for UI whose backend endpoint does
/// not exist yet. Every use is paired with a `// TODO(backend): ...` comment.
class NotConnectedBadge extends StatelessWidget {
  const NotConnectedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: BrovialColors.yellowLight,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: BrovialColors.black, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 16, color: BrovialColors.black),
          const SizedBox(width: 6),
          // Flexible: wraps instead of overflowing in narrow cards.
          Flexible(
            child: Text(
              context.l10n.notConnectedBadge,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: BrovialColors.black,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
