import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/brovial_card.dart';
import '../../../models/service.dart';
import 'service_icon.dart';

/// One trade in the catalog grid. The whole card opens the request form for
/// this service.
class ServiceCard extends StatelessWidget {
  const ServiceCard({super.key, required this.service});

  final Service service;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final p = context.palette;
    return Semantics(
      link: true,
      child: BrovialCard(
        onTap: () => context.go(AppRoutes.service(service.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ServiceIconTile(icon: service.icon),
            Gap.h16,
            Text(service.name, style: text.titleMedium),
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

/// Yellow rounded square with the service icon in black (same in both modes).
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
        color: BrovialColors.yellow,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: Icon(serviceIcon(icon), color: BrovialColors.black, size: size * 0.55),
    );
  }
}
