import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';
import 'brovial_button.dart';
import 'empty_state.dart';
import 'skeleton_loader.dart';

/// Loading state of a page or section: a skeleton in the shape of the content.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.variant = SkeletonVariant.list});

  final SkeletonVariant variant;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
      child: SkeletonLoader(variant: variant),
    );
  }
}

/// Error message with an optional retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    this.details,
    this.onRetry,
    this.icon = Icons.wifi_off_rounded,
  });

  final String title;
  final String? details;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final danger = context.palette.tone(StatusTone.danger);
    return Semantics(
      liveRegion: true,
      child: StateMessage(
        icon: icon,
        title: title,
        message: details,
        iconBackground: danger.background,
        iconColor: danger.foreground,
        action: onRetry == null
            ? null
            : BrovialButton.secondary(
                label: context.l10n.retry,
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
      ),
    );
  }
}

/// Older name of [ErrorState]; kept so existing screens need no change.
typedef ErrorView = ErrorState;
