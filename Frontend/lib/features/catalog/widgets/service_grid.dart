import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeleton_loader.dart';
import '../../../core/widgets/status_views.dart';
import '../../../providers/catalog_provider.dart';
import 'service_card.dart';

/// The service catalog as a responsive grid (1–4 columns), with loading,
/// error/retry and empty states. Loads the catalog on first build.
class ServiceGrid extends StatefulWidget {
  const ServiceGrid({super.key, this.compact = false});

  final bool compact;

  @override
  State<ServiceGrid> createState() => _ServiceGridState();
}

class _ServiceGridState extends State<ServiceGrid> {
  @override
  void initState() {
    super.initState();
    // After the first frame: load() notifies listeners, which is not allowed
    // while the widget tree is building. Does nothing if already loaded.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CatalogProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final l10n = context.l10n;

    if (!catalog.isLoaded && catalog.error == null) {
      return const LoadingView(variant: SkeletonVariant.grid);
    }
    if (catalog.error != null && catalog.services.isEmpty) {
      return ErrorView(
        title: l10n.servicesLoadError,
        details: describeError(l10n, catalog.error!),
        onRetry: () => catalog.load(force: true),
      );
    }
    if (catalog.services.isEmpty) {
      return EmptyState(title: l10n.servicesEmpty, icon: Icons.inbox_rounded);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = widget.compact ? (width >= 900 ? 6 : width >= 580 ? 4 : width >= 276 ? 3 : 2) : width < 520
            ? 1
            : width < 860
                ? 2
                : width < 1100
                    ? 3
                    : 4;
        return ResponsiveGrid(
          columns: columns,
          spacing: widget.compact ? 8 : 16,
          children: [
            for (final service in catalog.services) ServiceCard(key: ValueKey('service-card-${service.id}'), service: service, compact: widget.compact),
          ],
        );
      },
    );
  }
}

/// Rows of equal-height cells. Unlike GridView it needs no fixed aspect ratio,
/// so cards never overflow when texts wrap or the font is scaled up.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.columns,
    required this.children,
    this.spacing = 16,
  });

  final int columns;
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final cells = <Widget>[];
      for (var i = 0; i < columns; i++) {
        if (i > 0) cells.add(SizedBox(width: spacing));
        final index = start + i;
        cells.add(
          Expanded(
            child: index < children.length ? children[index] : const SizedBox(),
          ),
        );
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
      rows.add(
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells),
        ),
      );
    }
    return Column(children: rows);
  }
}
