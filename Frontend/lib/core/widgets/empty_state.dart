import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

/// Friendly "nothing here yet" block: icon in a soft circle, title, short
/// text and an optional action (usually the screen's primary action).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_rounded,
    this.action,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return StateMessage(icon: icon, title: title, message: message, action: action);
  }
}

/// Layout shared by [EmptyState] and the error state: centered, max 480 wide.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.iconBackground,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final Color? iconBackground;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.textStyles;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s48, horizontal: AppSpacing.s16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: iconBackground ?? p.surfaceMuted, shape: BoxShape.circle),
                child: Icon(icon, size: 34, color: iconColor ?? p.textMuted),
              ),
              Gap.h16,
              Text(title, style: text.titleMedium, textAlign: TextAlign.center),
              if (message != null) ...[
                Gap.h8,
                Text(message!, style: text.bodyMedium?.copyWith(color: p.textMuted), textAlign: TextAlign.center),
              ],
              if (action != null) ...[Gap.h24, action!],
            ],
          ),
        ),
      ),
    );
  }
}
