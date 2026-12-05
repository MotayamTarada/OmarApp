import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/status_views.dart';
import '../../../models/service.dart';
import '../../../providers/catalog_provider.dart';
import '../../catalog/widgets/service_card.dart';
import '../../catalog/widgets/service_grid.dart' show ResponsiveGrid;
import '../request_form_controller.dart';
import 'step_widgets.dart';

/// Step 1: choose one or more services (multi-select).
class ServicesStep extends StatelessWidget {
  const ServicesStep({super.key, required this.controller, required this.keyFor});

  final RequestFormController controller;
  final GlobalKey Function(String) keyFor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final catalog = context.watch<CatalogProvider>();

    Widget body;
    if (!catalog.isLoaded && catalog.error == null) {
      body = const LoadingView();
    } else if (catalog.error != null && catalog.services.isEmpty) {
      body = ErrorView(
        title: l10n.servicesLoadError,
        details: describeError(l10n, catalog.error!),
        onRetry: () => catalog.load(force: true),
      );
    } else {
      body = LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          return ResponsiveGrid(
            columns: w < 520 ? 1 : (w < 860 ? 2 : 3),
            spacing: 12,
            children: [
              for (final service in catalog.services)
                _SelectableServiceTile(
                  key: ValueKey('select-service-${service.id}'),
                  service: service,
                  selected: controller.isSelected(service.id),
                  errorText: controller.errorFor('service.${service.id}'),
                  onToggle: () => controller.toggleService(service.id),
                ),
            ],
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepTitle(
          key: keyFor('services'),
          title: l10n.formServicesTitle,
          hint: l10n.formServicesHint,
          errorText: controller.errorFor('services'),
        ),
        const SizedBox(height: 20),
        body,
      ],
    );
  }
}

class _SelectableServiceTile extends StatelessWidget {
  const _SelectableServiceTile({
    super.key,
    required this.service,
    required this.selected,
    required this.onToggle,
    this.errorText,
  });

  final Service service;
  final bool selected;
  final VoidCallback onToggle;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Material(
        color: selected ? context.palette.accentSoft : context.palette.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: errorText != null
                ? context.palette.error
                : (selected ? context.palette.text : context.palette.border),
            width: selected || errorText != null ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
            child: Row(
              children: [
                ServiceIconTile(icon: service.icon, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(service.name, style: text.titleMedium),
                      if (service.shortDescription != null)
                        Text(
                          service.shortDescription!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: context.palette.textMuted),
                        ),
                      if (errorText != null)
                        Text(
                          errorText!,
                          style: text.bodySmall?.copyWith(color: context.palette.error),
                        ),
                    ],
                  ),
                ),
                Checkbox(value: selected, onChanged: (_) => onToggle()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
