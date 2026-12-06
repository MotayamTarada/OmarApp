import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/l10n.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/brovial_button.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(color: BrovialColors.highlight, borderRadius: AppRadius.lgAll),
                child: const Icon(Icons.explore_off_rounded, size: 36, color: BrovialColors.black),
              ),
              Gap.h24,
              Text('404', style: text.displaySmall?.copyWith(color: context.palette.textMuted)),
              Gap.h8,
              Text(l10n.notFoundTitle, style: text.titleLarge),
              const SizedBox(height: 8),
              Text(
                l10n.notFoundText,
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: context.palette.textMuted),
              ),
              const SizedBox(height: 24),
              BrovialButton(label: l10n.backToHome, icon: Icons.home_rounded, onPressed: () => context.go(AppRoutes.home)),
            ],
          ),
        ),
      ),
    );
  }
}
