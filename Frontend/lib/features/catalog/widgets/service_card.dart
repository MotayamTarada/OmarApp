import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/brovial_card.dart';
import '../../../models/service.dart';
import 'service_icon.dart';

/// One trade in the catalog grid. The whole card opens the request form for
/// this service.
class ServiceCard extends StatelessWidget {
  const ServiceCard({super.key, required this.service, this.compact = false});

  final Service service;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final p = context.palette;
    if (compact) {
      return Semantics(
        link: true,
        child: Material(
          color: p.surfaceRaised,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.go(AppRoutes.service(service.id)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 62),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: p.ink,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(serviceIcon(service.icon), color: p.accent, size: 26),
                      ),
                    ),
                    Gap.h8,
                    if (MediaQuery.textScalerOf(context).scale(1) <= 1.3)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(service.name, maxLines: 1,
                            style: text.bodySmall?.copyWith(color: p.text, fontSize: 12)),
                      )
                    else
                      Text(service.name, textAlign: TextAlign.center,
                          style: text.bodySmall?.copyWith(color: p.text)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Semantics(
      link: true,
      child: BrovialCard(
        onTap: () => context.go(AppRoutes.service(service.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ServiceIconTile(icon: service.icon, size: 36),
                Gap.w12,
                Expanded(child: Text(service.name, style: text.titleLarge?.copyWith(fontSize: 20))),
              ],
            ),
            if (service.shortDescription != null) ...[
              Gap.h8,
              Text(service.shortDescription!, style: text.bodyMedium?.copyWith(color: p.textMuted, height: 1.5)),
            ],
            const Spacer(),
            Gap.h16,
            Row(
              children: [
                Flexible(
                  child: Text(context.l10n.serviceCardAction, style: text.labelLarge?.copyWith(color: p.text)),
                ),
                Gap.w4,
                Icon(Icons.arrow_forward_rounded, size: 18, color: p.text),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Rounded tile for a trade icon.
class ServiceIconTile extends StatelessWidget {
  const ServiceIconTile({super.key, required this.icon, this.size = 48});

  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.palette.accentSoft,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Icon(serviceIcon(icon), color: context.palette.onAccentSoft, size: size * 0.55),
    );
  }
}
