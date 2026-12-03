import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/status_views.dart';
import '../../models/admin_catalog.dart' show mentionsPainting, movedIds;
import '../../models/form_answer.dart' show formatApiDate;
import '../../models/project.dart';
import '../../providers/catalog_provider.dart';
import '../../services/admin_api.dart';
import '../../services/projects_api.dart';
import '../references/reference_pages.dart' show ApiImage, referenceMeta;
import '../request_form/engine/date_field.dart';
import '../request_form/media/media_picker_service.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/billing_widgets.dart' show StatusPill;
import 'admin_scaffold.dart';

/// Server limits (ProjectController / config uploads.max_image_bytes).
const projectMaxImages = 20;
const projectMaxImageMb = 10;
const _photoExtensions = {'jpg', 'jpeg', 'png', 'webp'};

StatusPill _publishedPill(AppLocalizations l10n, bool published) => published
    ? StatusPill(label: l10n.refPublished, background: BrovialColors.yellow, foreground: BrovialColors.black)
    : StatusPill(label: l10n.refDraft, background: BrovialColors.grey200, foreground: BrovialColors.grey700);

// ---------------------------------------------------------------- list

/// `/admin/referenzen`: all references incl. drafts, reorderable.
class AdminProjectsPage extends StatelessWidget {
  const AdminProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AdminScaffold(
      section: AdminSection.projects,
      title: l10n.adminNavReferences,
      actions: [
        FilledButton.icon(
          key: const ValueKey('project-new'),
          onPressed: () => context.go('/admin/referenzen/neu'),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(l10n.refNew),
        ),
      ],
      child: AsyncView<List<Project>>(
        load: api.projects,
        builder: (context, projects, reload) {
          if (projects.isEmpty) {
            return AdminBody(
              children: [ErrorView(title: l10n.refEmpty, icon: Icons.photo_library_outlined)],
            );
          }
          final ids = [for (final p in projects) p.id];
          Future<void> move(int index, int delta) async {
            final messenger = ScaffoldMessenger.of(context);
            try {
              await api.reorderProjects(movedIds(ids, index, delta));
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.orderSaved)));
              reload();
            } catch (e) {
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
            }
          }

          return AdminBody(
            children: [
              Card(
                child: Column(
                  children: [
                    for (final (i, p) in projects.indexed)
                      ListTile(
                        key: ValueKey('admin-project-${p.id}'),
                        minTileHeight: 76,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 64,
                            height: 48,
                            child: p.cover == null
                                ? const ColoredBox(
                                    color: BrovialColors.grey100,
                                    child: Icon(Icons.photo_outlined, color: BrovialColors.grey500),
                                  )
                                : ApiImage(path: p.cover!.thumbUrl),
                          ),
                        ),
                        title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text([l10n.refPhotos(p.images.length), referenceMeta(l10n, p)].where((s) => s.isNotEmpty).join(' · '), maxLines: 2),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _publishedPill(l10n, p.isPublished),
                            IconButton(
                              key: ValueKey('project-${p.id}-up'),
                              tooltip: l10n.catalogMoveUp(p.title),
                              onPressed: i == 0 ? null : () => move(i, -1),
                              icon: const Icon(Icons.arrow_upward),
                            ),
                            IconButton(
                              key: ValueKey('project-${p.id}-down'),
                              tooltip: l10n.catalogMoveDown(p.title),
                              onPressed: i == projects.length - 1 ? null : () => move(i, 1),
                              icon: const Icon(Icons.arrow_downward),
                            ),
                          ],
                        ),
                        onTap: () => context.go('/admin/referenzen/${p.id}'),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- form

class _ProjectForm extends StatefulWidget {
  const _ProjectForm({required this.submitLabel, required this.onSubmit, this.initial});

  final Project? initial;
  final String submitLabel;
  final Future<void> Function(Map<String, Object?> body) onSubmit;

  @override
  State<_ProjectForm> createState() => _ProjectFormState();
}

class _ProjectFormState extends State<_ProjectForm> {
  late final _title = TextEditingController(text: widget.initial?.title ?? '');
  late final _description = TextEditingController(text: widget.initial?.description ?? '');
  late final _city = TextEditingController(text: widget.initial?.city ?? '');
  late int? _serviceId = widget.initial?.serviceId;
  late DateTime? _completedOn = widget.initial?.completedOn;
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_title, _description, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final errors = <String, String>{
      if (_title.text.trim().length < 2) 'title': l10n.validationRequired,
      if (mentionsPainting(_title.text)) 'title': l10n.paintingRefused,
      if (mentionsPainting(_description.text)) 'description': l10n.paintingRefused,
    };
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _banner = l10n.formErrorSummary;
      });
      return;
    }
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    setState(() {
      _busy = true;
      _errors = const {};
      _banner = null;
    });
    try {
      await widget.onSubmit({
        'title': _title.text.trim(),
        'description': opt(_description),
        'service_id': _serviceId,
        'city': opt(_city),
        'completed_on': _completedOn == null ? null : formatApiDate(_completedOn!),
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errors = e.fieldErrors;
          _banner = describeError(l10n, e);
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final services = context.watch<CatalogProvider>().services;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_banner != null) ...[
          InfoBanner(key: const ValueKey('project-banner'), message: _banner!, icon: Icons.error_outline, isError: true),
          const SizedBox(height: 12),
        ],
        TextField(
          key: const ValueKey('project-title'),
          controller: _title,
          maxLength: 150,
          decoration: InputDecoration(labelText: l10n.refFieldTitle, errorText: _errors['title'], counterText: '', errorMaxLines: 2),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            final half = c.maxWidth < 560 ? c.maxWidth : (c.maxWidth - 16) / 2;
            return Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: half,
                  child: DropdownButtonFormField<int?>(
                    key: const ValueKey('project-service'),
                    initialValue: services.any((s) => s.id == _serviceId) ? _serviceId : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.refFieldService, errorText: _errors['service_id']),
                    items: [
                      DropdownMenuItem<int?>(value: null, child: Text(l10n.refNoService)),
                      for (final s in services)
                        DropdownMenuItem<int?>(
                          value: s.id,
                          child: Text(s.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (id) => setState(() => _serviceId = id),
                  ),
                ),
                SizedBox(
                  width: half,
                  child: TextField(
                    key: const ValueKey('project-city'),
                    controller: _city,
                    maxLength: 100,
                    decoration: InputDecoration(labelText: l10n.refFieldCity, errorText: _errors['city'], counterText: ''),
                  ),
                ),
                SizedBox(
                  width: half,
                  child: DateField(
                    key: const ValueKey('project-completed'),
                    label: l10n.refFieldCompleted,
                    value: _completedOn,
                    errorText: _errors['completed_on'],
                    firstDate: DateTime(2000),
                    lastDate: today(),
                    onChanged: (d) => setState(() => _completedOn = d),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('project-description'),
          controller: _description,
          minLines: 3,
          maxLines: 10,
          maxLength: 5000,
          decoration: InputDecoration(labelText: l10n.refFieldDescription, errorText: _errors['description'], counterText: '', errorMaxLines: 2),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(key: const ValueKey('project-save'), onPressed: _busy ? null : _submit, child: Text(widget.submitLabel)),
        ),
      ],
    );
  }
}

/// `/admin/referenzen/neu`: details first, photos on the next page.
class AdminNewProjectPage extends StatelessWidget {
  const AdminNewProjectPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdminScaffold(
      section: AdminSection.projects,
      title: l10n.refNew,
      child: AdminBody(
        children: [
          FormSection(
            child: _ProjectForm(
              submitLabel: l10n.refNew,
              onSubmit: (body) async {
                final router = GoRouter.of(context);
                final messenger = ScaffoldMessenger.of(context);
                final created = await context.read<AdminApi>().createProject(body);
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(l10n.refCreated)));
                router.go('/admin/referenzen/${created.id}');
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- editor

/// `/admin/referenzen/:id`: details, photos (upload, caption, order, delete), publish, delete.
class AdminProjectPage extends StatelessWidget {
  const AdminProjectPage({super.key, required this.projectId});

  final int projectId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AdminApi>();
    return AsyncView<Project>(
      load: () => api.project(projectId),
      builder: (context, project, reload) => _ProjectEditor(key: ValueKey(project.id), project: project, reload: reload),
    );
  }
}

class _ProjectEditor extends StatefulWidget {
  const _ProjectEditor({super.key, required this.project, required this.reload});

  final Project project;
  final VoidCallback reload;

  @override
  State<_ProjectEditor> createState() => _ProjectEditorState();
}

class _ProjectEditorState extends State<_ProjectEditor> {
  bool _busy = false;
  ({int done, int total})? _upload;
  String? _photoError;

  late Project _project = widget.project;

  Project get p => _project;

  @override
  void didUpdateWidget(covariant _ProjectEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.project != widget.project) _project = widget.project;
  }

  /// Fetches the project again without the page's loading spinner, so
  /// messages and the scroll position stay.
  Future<void> _refresh() async {
    if (!mounted) return;
    final api = context.read<AdminApi>();
    try {
      final fresh = await api.project(_project.id);
      if (mounted) setState(() => _project = fresh);
    } catch (_) {
      if (mounted) widget.reload();
    }
  }

  Future<void> _run(Future<Object?> Function() action, String success) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(success)));
      await _refresh();
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Picks photos, checks type / size / count like the server, uploads one by one.
  Future<void> _addPhotos() async {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    final messenger = ScaffoldMessenger.of(context);
    final free = projectMaxImages - p.images.length;
    if (free <= 0) {
      setState(() => _photoError = l10n.refPhotoLimit(projectMaxImages));
      return;
    }
    final picked = await context.read<MediaPickerService>().pickImages(limit: free);
    if (picked.isEmpty || !mounted) return;

    final errors = <String>[];
    final valid = <XFile>[];
    for (final file in picked) {
      final extension = file.name.contains('.') ? file.name.split('.').last.toLowerCase() : '';
      if (!_photoExtensions.contains(extension)) {
        errors.add(l10n.refPhotoType(file.name));
      } else if (await file.length() > projectMaxImageMb * 1024 * 1024) {
        errors.add(l10n.refPhotoSize(file.name, projectMaxImageMb));
      } else if (valid.length >= free) {
        errors.add(l10n.refPhotoLimit(projectMaxImages));
        break;
      } else {
        valid.add(file);
      }
    }
    var uploaded = 0;
    setState(() {
      _photoError = null;
      _upload = (done: 0, total: valid.length);
    });
    for (final file in valid) {
      try {
        await api.uploadProjectImage(p.id, file);
        uploaded++;
      } catch (e) {
        errors.add('${file.name}: ${describeError(l10n, e)}');
      }
      if (mounted) setState(() => _upload = (done: _upload!.done + 1, total: valid.length));
    }
    if (!mounted) return;
    setState(() {
      _upload = null;
      _photoError = errors.isEmpty ? null : errors.join('\n');
    });
    if (uploaded > 0) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.refUploaded(uploaded))));
      await _refresh();
    }
  }

  Future<void> _editCaption(ProjectImage image) async {
    final l10n = context.l10n;
    final caption = await showDialog<String>(
      context: context,
      builder: (_) => _CaptionDialog(initial: image.caption ?? ''),
    );
    if (caption == null || !mounted) return;
    await _run(() => context.read<AdminApi>().updateProjectImage(p.id, image.id, caption.trim().isEmpty ? null : caption.trim()), l10n.refSaved);
  }

  Future<bool> _confirm(String title, String text, String action) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BrovialColors.error, foregroundColor: BrovialColors.white),
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: BrovialColors.grey700);
    final imageIds = [for (final i in p.images) i.id];
    final upload = _upload;

    return AdminScaffold(
      section: AdminSection.projects,
      title: p.title,
      actions: [_publishedPill(l10n, p.isPublished)],
      child: AdminBody(
        children: [
          TextButton.icon(onPressed: () => context.go('/admin/referenzen'), icon: const Icon(Icons.arrow_back), label: Text(l10n.adminNavReferences)),
          const SizedBox(height: 8),
          FormSection(
            title: l10n.refPhotosTitle,
            trailing: FilledButton.icon(
              key: const ValueKey('project-add-photos'),
              onPressed: _busy || upload != null ? null : _addPhotos,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(l10n.refAddPhotos),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.refPhotosHint(projectMaxImageMb, projectMaxImages), style: text.bodySmall?.copyWith(color: BrovialColors.grey700)),
                if (upload != null) ...[
                  const SizedBox(height: 12),
                  Text(l10n.refUploading(upload.done, upload.total), key: const ValueKey('project-uploading')),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(value: upload.total == 0 ? null : upload.done / upload.total),
                ],
                if (_photoError != null) ...[
                  const SizedBox(height: 12),
                  InfoBanner(key: const ValueKey('project-photo-error'), message: _photoError!, icon: Icons.error_outline, isError: true),
                ],
                const SizedBox(height: 12),
                if (p.images.isEmpty)
                  Text(l10n.refNoPhotos, style: muted)
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final (i, image) in p.images.indexed)
                        SizedBox(
                          key: ValueKey('project-photo-${image.id}'),
                          width: 200,
                          child: Card(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            semanticContainer: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Stack(
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 4 / 3,
                                      child: ApiImage(path: image.thumbUrl, semanticLabel: image.caption),
                                    ),
                                    if (i == 0)
                                      Positioned(
                                        left: 6,
                                        top: 6,
                                        child: StatusPill(label: l10n.refCover, background: BrovialColors.yellow, foreground: BrovialColors.black),
                                      ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                                  child: Text(image.caption ?? '—', maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      key: ValueKey('photo-${image.id}-forward'),
                                      tooltip: l10n.refMoveForward,
                                      onPressed: _busy || i == 0
                                          ? null
                                          : () => _run(() => api.reorderProjectImages(p.id, movedIds(imageIds, i, -1)), l10n.orderSaved),
                                      icon: const Icon(Icons.arrow_back),
                                    ),
                                    IconButton(
                                      key: ValueKey('photo-${image.id}-caption'),
                                      tooltip: l10n.refEditCaption,
                                      onPressed: _busy ? null : () => _editCaption(image),
                                      icon: const Icon(Icons.edit_outlined),
                                    ),
                                    IconButton(
                                      key: ValueKey('photo-${image.id}-delete'),
                                      tooltip: l10n.refDeletePhoto,
                                      onPressed: _busy
                                          ? null
                                          : () async {
                                              final projectsApi = context.read<ProjectsApi>();
                                              if (await _confirm(l10n.refDeletePhoto, l10n.refDeletePhotoText, l10n.actionDelete) && mounted) {
                                                projectsApi.forget(image.thumbUrl);
                                                await _run(() => api.deleteProjectImage(p.id, image.id), l10n.refPhotoDeleted);
                                              }
                                            },
                                      icon: const Icon(Icons.delete_outline, color: BrovialColors.error),
                                    ),
                                    IconButton(
                                      key: ValueKey('photo-${image.id}-back'),
                                      tooltip: l10n.refMoveBack,
                                      onPressed: _busy || i == p.images.length - 1
                                          ? null
                                          : () => _run(() => api.reorderProjectImages(p.id, movedIds(imageIds, i, 1)), l10n.orderSaved),
                                      icon: const Icon(Icons.arrow_forward),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FormSection(
            title: l10n.employeeStatusTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.isPublished ? l10n.refStatusPublished : l10n.refStatusDraft, style: muted),
                if (!p.isPublished && p.images.isEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    l10n.refNeedPhoto,
                    key: const ValueKey('project-need-photo'),
                    style: text.bodySmall?.copyWith(color: BrovialColors.error),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (p.isPublished)
                      OutlinedButton(
                        key: const ValueKey('project-unpublish'),
                        onPressed: _busy ? null : () => _run(() => api.setProjectPublished(p.id, published: false), l10n.refUnpublishedDone),
                        child: Text(l10n.refUnpublish),
                      )
                    else
                      FilledButton.icon(
                        key: const ValueKey('project-publish'),
                        onPressed: _busy || p.images.isEmpty ? null : () => _run(() => api.setProjectPublished(p.id, published: true), l10n.refPublishedDone),
                        icon: const Icon(Icons.public),
                        label: Text(l10n.refPublish),
                      ),
                    OutlinedButton(
                      key: const ValueKey('project-delete'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: BrovialColors.error,
                        side: const BorderSide(color: BrovialColors.error),
                      ),
                      onPressed: _busy
                          ? null
                          : () async {
                              final router = GoRouter.of(context);
                              final messenger = ScaffoldMessenger.of(context);
                              if (!await _confirm(l10n.refDelete, l10n.refDeleteText(p.title), l10n.actionDelete) || !mounted) return;
                              setState(() => _busy = true);
                              try {
                                await api.deleteProject(p.id);
                                messenger
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(content: Text(l10n.refDeleted)));
                                router.go('/admin/referenzen');
                              } catch (e) {
                                messenger
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
                                if (mounted) setState(() => _busy = false);
                              }
                            },
                      child: Text(l10n.refDelete),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FormSection(
            title: l10n.serviceDetailsTitle,
            child: _ProjectForm(
              initial: p,
              submitLabel: l10n.actionSave,
              onSubmit: (body) async {
                final messenger = ScaffoldMessenger.of(context);
                await api.updateProject(p.id, body);
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(l10n.refSaved)));
                await _refresh();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CaptionDialog extends StatefulWidget {
  const _CaptionDialog({required this.initial});

  final String initial;

  @override
  State<_CaptionDialog> createState() => _CaptionDialogState();
}

class _CaptionDialogState extends State<_CaptionDialog> {
  late final _caption = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.refEditCaption),
      content: TextField(
        key: const ValueKey('photo-caption'),
        controller: _caption,
        maxLength: 255,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.refCaption, errorText: _error, errorMaxLines: 2),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          key: const ValueKey('photo-caption-save'),
          onPressed: () {
            if (mentionsPainting(_caption.text)) {
              setState(() => _error = l10n.paintingRefused);
              return;
            }
            Navigator.pop(context, _caption.text);
          },
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}
