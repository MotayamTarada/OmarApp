import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/project.dart';
import '../../providers/catalog_provider.dart';
import '../../services/projects_api.dart';
import '../catalog/widgets/service_grid.dart' show ResponsiveGrid;
import '../shared/async_view.dart';

/// Photo from the API (with the login token when there is one, so admins
/// also see drafts). Shows a grey box while loading and an icon on errors.
class ApiImage extends StatelessWidget {
  const ApiImage({super.key, required this.path, this.fit = BoxFit.cover, this.semanticLabel});

  final String path;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: context.read<ProjectsApi>().imageBytes(path),
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (snapshot.hasError || (snapshot.connectionState == ConnectionState.done && (bytes == null || bytes.isEmpty))) {
          return ColoredBox(color: context.palette.surfaceMuted, child: Center(child: Icon(Icons.broken_image_outlined, color: context.palette.textSubtle)));
        }
        if (bytes == null) return ColoredBox(color: context.palette.surfaceMuted);
        return Image.memory(bytes, fit: fit, gaplessPlayback: true, semanticLabel: semanticLabel);
      },
    );
  }
}

/// "Fertiggestellt: Mai 2026 · Berlin · Badsanierung"
String referenceMeta(AppLocalizations l10n, Project p) => [
      if (p.serviceName != null) p.serviceName!,
      if (p.city != null) p.city!,
      if (p.completedOn != null) formatMonthYear(p.completedOn!),
    ].join(' · ');

class ReferenceCard extends StatelessWidget {
  const ReferenceCard({super.key, required this.project, this.routePrefix = AppRoutes.references, this.showCover = true});

  final Project project;
  final String routePrefix;
  final bool showCover;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final p = project;
    final meta = referenceMeta(l10n, p);
    return Card(
      key: ValueKey('reference-${p.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('$routePrefix/${p.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showCover) AspectRatio(
              aspectRatio: 4 / 3,
              child: p.cover == null
                  ? ColoredBox(color: context.palette.surfaceMuted, child: Center(child: Icon(Icons.photo_outlined, size: 40, color: context.palette.textSubtle)))
                  : ApiImage(path: p.cover!.thumbUrl, semanticLabel: p.title),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleMedium),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(meta, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: context.palette.textMuted)),
                  ],
                  const SizedBox(height: 4),
                  Text(l10n.refPhotos(p.images.length), style: text.labelSmall?.copyWith(color: context.palette.textMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

int _columns(double width) => width < 520 ? 1 : (width < 900 ? 2 : 3);

// ---------------------------------------------------------------- list

/// `/referenzen?leistung=:id`: published references, filterable by service.
class ReferencesPage extends StatelessWidget {
  const ReferencesPage({super.key, this.serviceId});

  final int? serviceId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<ProjectsApi>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.refTitle, subtitle: l10n.refSubtitle),
          ContentWidth(
            verticalPadding: 32,
            child: AsyncView<List<Project>>(
              load: api.list,
              builder: (context, all, _) {
                if (all.isEmpty) return ErrorView(title: l10n.refEmpty, icon: Icons.photo_library_outlined);
                final catalog = context.watch<CatalogProvider>().services;
                final usedServices = {for (final p in all) if (p.serviceId != null) p.serviceId!};
                final shown = serviceId == null ? all : all.where((p) => p.serviceId == serviceId).toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (usedServices.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            key: const ValueKey('ref-filter-all'),
                            label: Text(l10n.refAll),
                            selected: serviceId == null,
                            onSelected: (_) => context.go(AppRoutes.references),
                          ),
                          for (final s in catalog.where((s) => usedServices.contains(s.id)))
                            ChoiceChip(
                              key: ValueKey('ref-filter-${s.id}'),
                              label: Text(s.name),
                              selected: serviceId == s.id,
                              onSelected: (_) => context.go('${AppRoutes.references}?leistung=${s.id}'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (shown.isEmpty)
                      ErrorView(title: l10n.refEmptyFilter, icon: Icons.photo_library_outlined)
                    else
                      LayoutBuilder(
                        builder: (context, c) => ResponsiveGrid(
                          columns: _columns(c.maxWidth),
                          spacing: 16,
                          children: [for (final p in shown) ReferenceCard(project: p)],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- detail

/// `/referenzen/:id`: photos, description and a link to request a similar job.
class ReferenceDetailPage extends StatelessWidget {
  const ReferenceDetailPage({super.key, required this.projectId});

  final int projectId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<ProjectsApi>();
    return AsyncView<Project>(
      load: () => api.detail(projectId),
      builder: (context, p, _) {
        final text = Theme.of(context).textTheme;
        final meta = referenceMeta(l10n, p);
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(title: p.title, subtitle: meta.isEmpty ? null : meta),
              ContentWidth(
                verticalPadding: 24,
                maxWidth: 1000,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => context.go(AppRoutes.references),
                        icon: const Icon(Icons.arrow_back),
                        label: Text(l10n.refBack),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (p.images.isNotEmpty) ProjectGallery(images: p.images, title: p.title),
                    if (p.description != null) ...[
                      const SizedBox(height: 24),
                      Text(p.description!, key: const ValueKey('ref-description'), style: text.bodyLarge),
                    ],
                    if (p.completedOn != null) ...[
                      const SizedBox(height: 12),
                      Text(l10n.refCompleted(formatMonthYear(p.completedOn!)), style: text.bodyMedium?.copyWith(color: context.palette.textMuted)),
                    ],
                    const SizedBox(height: 28),
                    Align(
                      alignment: Breakpoints.isCompact(context) ? Alignment.center : Alignment.centerLeft,
                      child: FilledButton.icon(
                        key: const ValueKey('ref-request'),
                        onPressed: () => context.go(p.serviceId == null ? AppRoutes.newRequest : AppRoutes.newRequestFor(p.serviceId!)),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: Text(l10n.refRequestCta),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Large photo with previous / next and a strip of thumbnails; tap to enlarge.
class ProjectGallery extends StatefulWidget {
  const ProjectGallery({super.key, required this.images, required this.title});

  final List<ProjectImage> images;
  final String title;

  @override
  State<ProjectGallery> createState() => _ProjectGalleryState();
}

class _ProjectGalleryState extends State<ProjectGallery> {
  int _index = 0;

  void _go(int index) => setState(() => _index = index.clamp(0, widget.images.length - 1));

  Future<void> _enlarge() => showDialog<void>(
        context: context,
        builder: (context) => Dialog.fullscreen(
          backgroundColor: BrovialColors.black,
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: ApiImage(path: widget.images[_index].url, fit: BoxFit.contain, semanticLabel: widget.images[_index].caption ?? widget.title),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  key: const ValueKey('ref-close'),
                  tooltip: context.l10n.mediaClose,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final images = widget.images;
    final current = images[_index];
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 3 / 2,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: context.palette.surfaceMuted,
                  child: Semantics(
                    button: true,
                    label: l10n.refOpenPhoto,
                    child: InkWell(
                      key: const ValueKey('ref-photo'),
                      onTap: _enlarge,
                      child: ApiImage(path: current.url, fit: BoxFit.contain, semanticLabel: current.caption ?? widget.title),
                    ),
                  ),
                ),
                if (images.length > 1) ...[
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton.filledTonal(
                        key: const ValueKey('ref-prev'),
                        tooltip: l10n.refPrevPhoto,
                        onPressed: _index == 0 ? null : () => _go(_index - 1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton.filledTonal(
                        key: const ValueKey('ref-next'),
                        tooltip: l10n.refNextPhoto,
                        onPressed: _index == images.length - 1 ? null : () => _go(_index + 1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(current.caption ?? '', key: const ValueKey('ref-caption'), style: text.bodyMedium?.copyWith(color: context.palette.textMuted)),
            ),
            if (images.length > 1) Text(l10n.refPhotoOf(_index + 1, images.length), key: const ValueKey('ref-counter'), style: text.labelMedium),
          ],
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => Semantics(
                button: true,
                selected: i == _index,
                label: l10n.refPhotoOf(i + 1, images.length),
                child: InkWell(
                  key: ValueKey('ref-thumb-$i'),
                  onTap: () => _go(i),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 96,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: i == _index ? context.palette.accent : context.palette.border, width: i == _index ? 3 : 1),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ApiImage(path: images[i].thumbUrl),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------- home section

/// "Aus unserer Arbeit": the first three references on the start page.
/// Hidden while there are none (or the API is unreachable).
class HomeReferencesSection extends StatefulWidget {
  const HomeReferencesSection({super.key});

  @override
  State<HomeReferencesSection> createState() => _HomeReferencesSectionState();
}

class _HomeReferencesSectionState extends State<HomeReferencesSection> {
  late final Future<List<Project>> _projects = context.read<ProjectsApi>().list().catchError((Object _) => <Project>[]);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return FutureBuilder<List<Project>>(
      future: _projects,
      builder: (context, snapshot) {
        final projects = snapshot.data ?? const [];
        if (projects.isEmpty) return const SizedBox.shrink();
        return ContentWidth(
          key: const ValueKey('home-references'),
          verticalPadding: 56,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.refHomeTitle, style: text.headlineMedium),
              const SizedBox(height: 8),
              Text(l10n.refSubtitle, style: text.bodyLarge?.copyWith(color: context.palette.textMuted)),
              const SizedBox(height: 28),
              LayoutBuilder(
                builder: (context, c) => ResponsiveGrid(
                  columns: _columns(c.maxWidth),
                  spacing: 16,
                  children: [for (final p in projects.take(3)) ReferenceCard(project: p, showCover: false)],
                ),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.center,
                child: OutlinedButton.icon(
                  key: const ValueKey('home-references-all'),
                  onPressed: () => context.go(AppRoutes.references),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.refHomeAll),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
