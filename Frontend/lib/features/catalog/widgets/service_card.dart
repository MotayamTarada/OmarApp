import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/service.dart';
import 'service_icon.dart';

class ServiceCard extends StatelessWidget {
  const ServiceCard({super.key, required this.service});

  final Service service;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: InkWell(
        onTap: () => context.go(AppRoutes.service(service.id)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ServiceIconTile(icon: service.icon),
              const SizedBox(height: 16),
              Text(service.name, style: text.titleMedium),
              if (service.shortDescription != null) ...[
                const SizedBox(height: 6),
                Text(
                  service.shortDescription!,
                  style: text.bodyMedium?.copyWith(color: BrovialColors.grey700),
                ),
              ],
              const Spacer(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.serviceQuestionCount(service.questionCount),
                      style: text.labelMedium?.copyWith(color: BrovialColors.grey700),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yellow rounded square with the service icon in black.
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
