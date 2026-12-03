import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/l10n/enum_labels.dart';
import '../../core/l10n/l10n.dart';
import '../../core/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/info_banner.dart';
import '../../models/admin_catalog.dart';
import '../../models/question.dart';
import '../../services/admin_api.dart';
import '../catalog/widgets/service_card.dart' show ServiceIconTile;
import '../catalog/widgets/service_icon.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/billing_widgets.dart' show StatusPill;
import 'admin_scaffold.dart';

StatusPill _inactivePill(AppLocalizations l10n) =>
    StatusPill(label: l10n.catalogInactive, background: BrovialColors.grey200, foreground: BrovialColors.grey700);

/// Runs a catalog action with a snackbar for success or the German error.
Future<bool> _runAction(BuildContext context, Future<Object?> Function() action, String success) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(success)));
    return true;
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    return false;
  }
}

Future<bool> _confirmDelete(BuildContext context, String title, String text) async {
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
          child: Text(l10n.actionDelete),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Up / down buttons for reordering lists.
class _MoveButtons extends StatelessWidget {
  const _MoveButtons({required this.keyPrefix, required this.name, required this.onUp, required this.onDown});

  final String keyPrefix;
  final String name;
  final VoidCallback? onUp;
  final VoidCallback? onDown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(key: ValueKey('$keyPrefix-up'), tooltip: l10n.catalogMoveUp(name), onPressed: onUp, icon: const Icon(Icons.arrow_upward)),
        IconButton(key: ValueKey('$keyPrefix-down'), tooltip: l10n.catalogMoveDown(name), onPressed: onDown, icon: const Icon(Icons.arrow_downward)),
      ],
    );
  }
}

// ---------------------------------------------------------------- service list

/// `/admin/leistungen`: all services incl. inactive ones, in catalog order.
class AdminServicesPage extends StatelessWidget {
  const AdminServicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AdminScaffold(
      section: AdminSection.services,
      title: l10n.adminNavServices,
      actions: [
        FilledButton.icon(
          key: const ValueKey('service-new'),
          onPressed: () => context.go('/admin/leistungen/neu'),
          icon: const Icon(Icons.add),
          label: Text(l10n.catalogNew),
        ),
      ],
      child: AsyncView<({List<CatalogService> services, List<String> icons})>(
        load: api.catalog,
        builder: (context, data, reload) {
          final services = data.services;
          final ids = [for (final s in services) s.id];
          Future<void> move(int index, int delta) async {
            if (await _runAction(context, () => api.reorderServices(movedIds(ids, index, delta)), l10n.orderSaved)) reload();
          }

          return AdminBody(
            children: [
              InfoBanner(message: l10n.catalogPaintingNote),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    for (final (i, s) in services.indexed)
                      ListTile(
                        key: ValueKey('catalog-service-${s.id}'),
                        minTileHeight: 72,
                        leading: Opacity(opacity: s.isActive ? 1 : 0.4, child: ServiceIconTile(icon: s.icon, size: 40)),
                        title: Text(s.name),
                        subtitle: Text('${l10n.catalogQuestionCount(s.questionCount)} · ${l10n.catalogUsedIn(s.requestCount)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!s.isActive) _inactivePill(l10n),
                            _MoveButtons(
                              keyPrefix: 'service-${s.id}',
                              name: s.name,
                              onUp: i == 0 ? null : () => move(i, -1),
                              onDown: i == services.length - 1 ? null : () => move(i, 1),
                            ),
                          ],
                        ),
                        onTap: () => context.go('/admin/leistungen/${s.id}'),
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

// ---------------------------------------------------------------- service form

class _ServiceForm extends StatefulWidget {
  const _ServiceForm({required this.icons, required this.submitLabel, required this.onSubmit, this.initial, this.showActiveSwitch = false});

  final List<String> icons;
  final CatalogService? initial;
  final String submitLabel;
  final bool showActiveSwitch;
  final Future<void> Function(Map<String, Object?> body) onSubmit;

  @override
  State<_ServiceForm> createState() => _ServiceFormState();
}

class _ServiceFormState extends State<_ServiceForm> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _slug = TextEditingController(text: widget.initial?.slug ?? '');
  late final _short = TextEditingController(text: widget.initial?.shortDescription ?? '');
  late final _description = TextEditingController(text: widget.initial?.description ?? '');
  late String _icon = widget.initial?.icon ?? 'handyman';
  bool _active = false;
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _slug, _short, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final fields = {'name': _name, if (widget.initial == null) 'slug': _slug, 'short_description': _short, 'description': _description};
    final errors = <String, String>{
      if (_name.text.trim().length < 2) 'name': l10n.validationRequired,
      for (final MapEntry(key: k, value: c) in fields.entries)
        if (mentionsPainting(c.text)) k: l10n.paintingRefused,
    };
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _banner = errors.values.contains(l10n.paintingRefused) ? l10n.paintingRefused : l10n.formErrorSummary;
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
        'name': _name.text.trim(),
        if (widget.initial == null && opt(_slug) != null) 'slug': opt(_slug),
        'icon': _icon,
        'short_description': opt(_short),
        'description': opt(_description),
        if (widget.showActiveSwitch) 'is_active': _active,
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
    final icons = widget.icons.contains(_icon) ? widget.icons : [...widget.icons, _icon];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_banner != null) ...[
          InfoBanner(key: const ValueKey('service-banner'), message: _banner!, icon: Icons.error_outline, isError: true),
          const SizedBox(height: 12),
        ],
        TextField(
          key: const ValueKey('service-name'),
          controller: _name,
          maxLength: 120,
          decoration: InputDecoration(labelText: l10n.serviceName, errorText: _errors['name'], counterText: ''),
        ),
        const SizedBox(height: 12),
        if (widget.initial == null) ...[
          TextField(
            key: const ValueKey('service-slug'),
            controller: _slug,
            maxLength: 120,
            decoration: InputDecoration(labelText: l10n.serviceSlug, helperText: l10n.serviceSlugHint, errorText: _errors['slug'], counterText: '', helperMaxLines: 2),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          key: const ValueKey('service-short'),
          controller: _short,
          maxLength: 255,
          decoration: InputDecoration(labelText: l10n.serviceShort, errorText: _errors['short_description'], counterText: ''),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('service-description'),
          controller: _description,
          minLines: 3,
          maxLines: 8,
          maxLength: 5000,
          decoration: InputDecoration(labelText: l10n.serviceDescription, errorText: _errors['description'], counterText: ''),
        ),
        const SizedBox(height: 12),
        Text(l10n.serviceIcon, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final name in icons)
              Semantics(
                button: true,
                selected: name == _icon,
                label: l10n.serviceIconOption(name),
                excludeSemantics: true,
                child: InkWell(
                  key: ValueKey('icon-$name'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => setState(() => _icon = name),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: name == _icon ? BrovialColors.yellow : BrovialColors.grey50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: name == _icon ? BrovialColors.black : BrovialColors.grey200, width: name == _icon ? 2 : 1),
                    ),
                    child: Icon(serviceIcon(name), color: BrovialColors.black),
                  ),
                ),
              ),
          ],
        ),
        if (_errors['icon'] != null) Text(_errors['icon']!, style: const TextStyle(color: BrovialColors.error)),
        if (widget.showActiveSwitch)
          SwitchListTile(
            key: const ValueKey('service-show-now'),
            contentPadding: EdgeInsets.zero,
            value: _active,
            onChanged: (v) => setState(() => _active = v),
            title: Text(l10n.serviceShowNow),
            subtitle: Text(l10n.serviceShowNowHint),
          ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(key: const ValueKey('service-save'), onPressed: _busy ? null : _submit, child: Text(widget.submitLabel)),
        ),
      ],
    );
  }
}

/// `/admin/leistungen/neu`
class AdminNewServicePage extends StatelessWidget {
  const AdminNewServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AdminScaffold(
      section: AdminSection.services,
      title: l10n.catalogNew,
      child: AsyncView<({List<CatalogService> services, List<String> icons})>(
        load: api.catalog,
        builder: (context, data, _) => AdminBody(
          children: [
            InfoBanner(message: l10n.catalogPaintingNote),
            const SizedBox(height: 12),
            FormSection(
              child: _ServiceForm(
                icons: data.icons,
                submitLabel: l10n.catalogNew,
                showActiveSwitch: true,
                onSubmit: (body) async {
                  final router = GoRouter.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  final created = await api.createService(body);
                  messenger.showSnackBar(SnackBar(content: Text(l10n.serviceCreated)));
                  router.go('/admin/leistungen/${created.id}');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- service detail

/// `/admin/leistungen/:id`: details, status, questions and options.
class AdminServicePage extends StatelessWidget {
  const AdminServicePage({super.key, required this.serviceId});

  final int serviceId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AdminApi>();
    return AsyncView<({CatalogService service, List<String> icons})>(
      load: () async {
        final results = await Future.wait([api.catalogService(serviceId), api.catalog()]);
        final catalog = results[1] as ({List<CatalogService> services, List<String> icons});
        return (service: results[0] as CatalogService, icons: catalog.icons);
      },
      builder: (context, data, reload) => _ServiceEditor(key: ValueKey(data.service.id), service: data.service, icons: data.icons, reload: reload),
    );
  }
}

class _ServiceEditor extends StatelessWidget {
  const _ServiceEditor({super.key, required this.service, required this.icons, required this.reload});

  final CatalogService service;
  final List<String> icons;
  final VoidCallback reload;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    final s = service;
    final muted = Theme.of(context).textTheme.bodyMedium?.copyWith(color: BrovialColors.grey700);
    Future<void> run(Future<Object?> Function() action, String success) async {
      if (await _runAction(context, action, success)) reload();
    }

    final questionIds = [for (final q in s.questions) q.id];

    return AdminScaffold(
      section: AdminSection.services,
      title: s.name,
      actions: [if (!s.isActive) _inactivePill(l10n)],
      child: AdminBody(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/admin/leistungen'),
            icon: const Icon(Icons.arrow_back),
            label: Text(l10n.adminNavServices),
          ),
          const SizedBox(height: 8),
          FormSection(
            title: l10n.serviceDetailsTitle,
            child: _ServiceForm(
              icons: icons,
              initial: s,
              submitLabel: l10n.actionSave,
              onSubmit: (body) async {
                await api.updateService(s.id, body);
                if (context.mounted) await run(() async => null, l10n.serviceSaved);
              },
            ),
          ),
          const SizedBox(height: 16),
          FormSection(
            title: l10n.employeeStatusTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.isActive ? l10n.serviceStatusActive : l10n.serviceStatusInactive, style: muted),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton(
                      key: const ValueKey('service-toggle'),
                      onPressed: () => run(
                        () => api.setServiceActive(s.id, active: !s.isActive),
                        s.isActive ? l10n.serviceDeactivated : l10n.serviceActivated,
                      ),
                      child: Text(s.isActive ? l10n.actionDeactivate : l10n.actionActivate),
                    ),
                    if (s.canDelete)
                      OutlinedButton(
                        key: const ValueKey('service-delete'),
                        style: OutlinedButton.styleFrom(foregroundColor: BrovialColors.error, side: const BorderSide(color: BrovialColors.error)),
                        onPressed: () async {
                          final router = GoRouter.of(context);
                          if (!await _confirmDelete(context, l10n.serviceDeleteTitle, l10n.serviceDeleteText(s.name))) return;
                          if (!context.mounted) return;
                          if (await _runAction(context, () => api.deleteService(s.id), l10n.serviceDeleted)) router.go('/admin/leistungen');
                        },
                        child: Text(l10n.actionDelete),
                      ),
                  ],
                ),
                if (!s.canDelete) ...[
                  const SizedBox(height: 8),
                  Text(l10n.serviceUsedInfo(s.requestCount), key: const ValueKey('service-used'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: BrovialColors.grey700)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FormSection(
            title: l10n.serviceQuestionsTitle,
            trailing: FilledButton.icon(
              key: const ValueKey('question-new'),
              onPressed: () async {
                final saved = await showDialog<bool>(context: context, builder: (_) => _QuestionDialog(serviceId: s.id));
                if (saved == true) reload();
              },
              icon: const Icon(Icons.add),
              label: Text(l10n.cqNew),
            ),
            child: s.questions.isEmpty
                ? Text(l10n.serviceNoQuestions, style: muted)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, q) in s.questions.indexed) ...[
                        _QuestionCard(
                          question: q,
                          onUp: i == 0 ? null : () => run(() => api.reorderQuestions(s.id, movedIds(questionIds, i, -1)), l10n.orderSaved),
                          onDown: i == s.questions.length - 1 ? null : () => run(() => api.reorderQuestions(s.id, movedIds(questionIds, i, 1)), l10n.orderSaved),
                          run: run,
                          reload: reload,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatefulWidget {
  const _QuestionCard({required this.question, required this.onUp, required this.onDown, required this.run, required this.reload});

  final CatalogQuestion question;
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final Future<void> Function(Future<Object?> Function() action, String success) run;
  final VoidCallback reload;

  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  final _newOption = TextEditingController();
  String? _optionError;

  @override
  void dispose() {
    _newOption.dispose();
    super.dispose();
  }

  Future<void> _addOption() async {
    final l10n = context.l10n;
    final label = _newOption.text.trim();
    if (label.isEmpty) {
      setState(() => _optionError = l10n.validationRequired);
      return;
    }
    if (mentionsPainting(label)) {
      setState(() => _optionError = l10n.paintingRefused);
      return;
    }
    try {
      await context.read<AdminApi>().createOption(widget.question.id, label);
      _newOption.clear();
      setState(() => _optionError = null);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.coCreated)));
      widget.reload();
    } on ApiException catch (e) {
      if (mounted) setState(() => _optionError = e.fieldErrors['label'] ?? e.fieldErrors['value'] ?? describeError(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    final q = widget.question;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: BrovialColors.grey700);
    final optionIds = [for (final o in q.options) o.id];

    return Card(
      key: ValueKey('catalog-question-${q.id}'),
      semanticContainer: false,
      color: q.isActive ? null : BrovialColors.grey50,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(q.label, style: text.titleSmall),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          StatusPill(label: fieldTypeLabel(l10n, q.fieldType), background: BrovialColors.grey100, foreground: BrovialColors.black),
                          if (q.unit != null) StatusPill(label: unitLabel(l10n, q.unit!), background: BrovialColors.grey100, foreground: BrovialColors.black),
                          if (q.isRequired) StatusPill(label: l10n.cqRequiredShort, background: BrovialColors.yellowLight, foreground: BrovialColors.black),
                          if (!q.isActive) _inactivePill(l10n),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(l10n.cqAnswered(q.answerCount), style: muted),
                    ],
                  ),
                ),
                _MoveButtons(keyPrefix: 'question-${q.id}', name: q.label, onUp: widget.onUp, onDown: widget.onDown),
              ],
            ),
            Wrap(
              spacing: 4,
              children: [
                TextButton.icon(
                  key: ValueKey('question-edit-${q.id}'),
                  onPressed: () async {
                    final saved = await showDialog<bool>(context: context, builder: (_) => _QuestionDialog(serviceId: q.serviceId, question: q));
                    if (saved == true) widget.reload();
                  },
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(l10n.actionEdit),
                ),
                TextButton.icon(
                  key: ValueKey('question-toggle-${q.id}'),
                  onPressed: () => widget.run(() => api.setQuestionActive(q.id, active: !q.isActive), q.isActive ? l10n.cqDeactivated : l10n.cqActivated),
                  icon: Icon(q.isActive ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 18),
                  label: Text(q.isActive ? l10n.actionDeactivate : l10n.actionActivate),
                ),
                if (q.canDelete)
                  TextButton.icon(
                    key: ValueKey('question-delete-${q.id}'),
                    style: TextButton.styleFrom(foregroundColor: BrovialColors.error),
                    onPressed: () async {
                      if (await _confirmDelete(context, l10n.cqDeleteTitle, l10n.cqDeleteText(q.label)) && context.mounted) {
                        await widget.run(() => api.deleteQuestion(q.id), l10n.cqDeleted);
                      }
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text(l10n.actionDelete),
                  ),
              ],
            ),
            if (q.isChoice) ...[
              const Divider(),
              Text(l10n.coTitle, style: text.labelLarge),
              if (q.hiddenForLackOfOptions)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(l10n.cqHiddenNoOptions, key: ValueKey('question-hidden-${q.id}'), style: const TextStyle(color: BrovialColors.error)),
                ),
              for (final (i, o) in q.options.indexed)
                Padding(
                  key: ValueKey('catalog-option-${o.id}'),
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: o.label, style: o.isActive ? null : const TextStyle(color: BrovialColors.grey500, decoration: TextDecoration.lineThrough)),
                              TextSpan(text: '  ${l10n.coChosen(o.answerCount)}', style: muted),
                            ],
                          ),
                        ),
                      ),
                      _MoveButtons(
                        keyPrefix: 'option-${o.id}',
                        name: o.label,
                        onUp: i == 0 ? null : () => widget.run(() => api.reorderOptions(q.id, movedIds(optionIds, i, -1)), l10n.orderSaved),
                        onDown: i == q.options.length - 1 ? null : () => widget.run(() => api.reorderOptions(q.id, movedIds(optionIds, i, 1)), l10n.orderSaved),
                      ),
                      PopupMenuButton<String>(
                        key: ValueKey('option-menu-${o.id}'),
                        tooltip: l10n.coEdit,
                        onSelected: (action) async {
                          switch (action) {
                            case 'edit':
                              final saved = await showDialog<bool>(context: context, builder: (_) => _OptionDialog(option: o));
                              if (saved == true) widget.reload();
                            case 'toggle':
                              await widget.run(() => api.setOptionActive(o.id, active: !o.isActive), o.isActive ? l10n.coDeactivated : l10n.coActivated);
                            case 'delete':
                              if (await _confirmDelete(context, l10n.coDeleteTitle, l10n.coDeleteText(o.label)) && context.mounted) {
                                await widget.run(() => api.deleteOption(o.id), l10n.coDeleted);
                              }
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(value: 'edit', child: Text(l10n.actionEdit)),
                          PopupMenuItem(value: 'toggle', child: Text(o.isActive ? l10n.actionDeactivate : l10n.actionActivate)),
                          if (o.canDelete) PopupMenuItem(value: 'delete', child: Text(l10n.actionDelete)),
                        ],
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      key: ValueKey('option-new-${q.id}'),
                      controller: _newOption,
                      maxLength: 255,
                      onSubmitted: (_) => _addOption(),
                      decoration: InputDecoration(labelText: l10n.coNew, errorText: _optionError, counterText: '', isDense: true, errorMaxLines: 2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton(key: ValueKey('option-add-${q.id}'), onPressed: _addOption, child: Text(l10n.coAdd)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- dialogs

/// Create or edit a question. Calls the API itself and pops `true` once saved.
class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({required this.serviceId, this.question});

  final int serviceId;
  final CatalogQuestion? question;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  late final CatalogQuestion? q = widget.question;
  late final _label = TextEditingController(text: q?.label ?? '');
  late final _help = TextEditingController(text: q?.helpText ?? '');
  late final _placeholder = TextEditingController(text: q?.placeholder ?? '');
  late final _min = TextEditingController(text: q?.minValue == null ? '' : OfferMath.formatInput((q!.minValue! * 100).round()));
  late final _max = TextEditingController(text: q?.maxValue == null ? '' : OfferMath.formatInput((q!.maxValue! * 100).round()));
  late FieldType _type = q?.fieldType ?? FieldType.singleChoice;
  late String _category = q?.category ?? 'allgemein';
  late QuantityUnit? _unit = q?.unit;
  late bool _required = q?.isRequired ?? false;
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_label, _help, _placeholder, _min, _max]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final number = _type == FieldType.number;
    final min = number && _min.text.trim().isNotEmpty ? OfferMath.parseHundredths(_min.text) : null;
    final max = number && _max.text.trim().isNotEmpty ? OfferMath.parseHundredths(_max.text) : null;
    final errors = <String, String>{
      if (_label.text.trim().isEmpty) 'label': l10n.validationRequired,
      if (mentionsPainting(_label.text)) 'label': l10n.paintingRefused,
      if (mentionsPainting(_help.text)) 'help_text': l10n.paintingRefused,
      if (mentionsPainting(_placeholder.text)) 'placeholder': l10n.paintingRefused,
      if (number && _min.text.trim().isNotEmpty && min == null) 'min_value': l10n.cqNumberInvalid,
      if (number && _max.text.trim().isNotEmpty && max == null) 'max_value': l10n.cqNumberInvalid,
      if (min != null && max != null && min > max) 'max_value': l10n.cqMinMax,
    };
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    String? opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final body = <String, Object?>{
      'label': _label.text.trim(),
      'help_text': opt(_help),
      'placeholder': opt(_placeholder),
      'field_type': _type.apiValue,
      'category': _category,
      'unit': number ? _unit?.apiValue : null,
      'min_value': min == null ? null : min / 100,
      'max_value': max == null ? null : max / 100,
      'is_required': _required,
    };
    final api = context.read<AdminApi>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _errors = const {};
      _banner = null;
    });
    try {
      if (q == null) {
        await api.createQuestion(widget.serviceId, body);
      } else {
        await api.updateQuestion(q!.id, body);
      }
      messenger.showSnackBar(SnackBar(content: Text(q == null ? l10n.cqCreated : l10n.cqSaved)));
      navigator.pop(true);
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
    final locked = (q?.answerCount ?? 0) > 0;
    final number = _type == FieldType.number;
    final categories = {'allgemein': l10n.cqCategoryAllgemein, 'menge': l10n.cqCategoryMenge, 'material': l10n.cqCategoryMaterial};
    return AlertDialog(
      title: Text(q == null ? l10n.cqNew : l10n.cqEdit),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_banner != null) ...[
                InfoBanner(key: const ValueKey('question-banner'), message: _banner!, icon: Icons.error_outline, isError: true),
                const SizedBox(height: 12),
              ],
              TextField(
                key: const ValueKey('question-label'),
                controller: _label,
                maxLength: 255,
                decoration: InputDecoration(labelText: l10n.cqLabel, errorText: _errors['label'], counterText: '', errorMaxLines: 2),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<FieldType>(
                key: const ValueKey('question-type'),
                initialValue: _type,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.cqType,
                  helperText: locked ? l10n.cqTypeLocked : null,
                  helperMaxLines: 3,
                  errorText: _errors['field_type'],
                  errorMaxLines: 3,
                ),
                items: [for (final t in FieldType.values) DropdownMenuItem(value: t, child: Text(fieldTypeLabel(l10n, t)))],
                onChanged: locked ? null : (t) => setState(() => _type = t ?? _type),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const ValueKey('question-category'),
                initialValue: _category,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.cqCategory),
                items: [for (final MapEntry(key: k, value: v) in categories.entries) DropdownMenuItem(value: k, child: Text(v))],
                onChanged: (c) => setState(() => _category = c ?? _category),
              ),
              if (number) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<QuantityUnit?>(
                  key: const ValueKey('question-unit'),
                  initialValue: _unit,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.cqUnit, errorText: _errors['unit']),
                  items: [
                    DropdownMenuItem<QuantityUnit?>(value: null, child: Text(l10n.cqNoUnit)),
                    for (final u in QuantityUnit.values) DropdownMenuItem<QuantityUnit?>(value: u, child: Text(unitLabel(l10n, u))),
                  ],
                  onChanged: (u) => setState(() => _unit = u),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('question-min'),
                        controller: _min,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: l10n.cqMin, errorText: _errors['min_value'], errorMaxLines: 3),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('question-max'),
                        controller: _max,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: l10n.cqMax, errorText: _errors['max_value'], errorMaxLines: 3),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('question-help'),
                controller: _help,
                maxLength: 500,
                decoration: InputDecoration(labelText: l10n.cqHelp, errorText: _errors['help_text'], counterText: ''),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('question-placeholder'),
                controller: _placeholder,
                maxLength: 255,
                decoration: InputDecoration(labelText: l10n.cqPlaceholder, errorText: _errors['placeholder'], counterText: ''),
              ),
              SwitchListTile(
                key: const ValueKey('question-required'),
                contentPadding: EdgeInsets.zero,
                value: _required,
                onChanged: (v) => setState(() => _required = v),
                title: Text(l10n.cqRequired),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(key: const ValueKey('question-save'), onPressed: _busy ? null : _save, child: Text(l10n.actionSave)),
      ],
    );
  }
}

class _OptionDialog extends StatefulWidget {
  const _OptionDialog({required this.option});

  final CatalogOption option;

  @override
  State<_OptionDialog> createState() => _OptionDialogState();
}

class _OptionDialogState extends State<_OptionDialog> {
  late final _label = TextEditingController(text: widget.option.label);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final label = _label.text.trim();
    if (label.isEmpty || mentionsPainting(label)) {
      setState(() => _error = label.isEmpty ? l10n.validationRequired : l10n.paintingRefused);
      return;
    }
    final api = context.read<AdminApi>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await api.updateOption(widget.option.id, label);
      messenger.showSnackBar(SnackBar(content: Text(l10n.coSaved)));
      navigator.pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fieldErrors['label'] ?? describeError(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.coEdit),
      content: TextField(
        key: const ValueKey('option-label'),
        controller: _label,
        maxLength: 255,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.coLabel, errorText: _error, counterText: '', errorMaxLines: 2),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(key: const ValueKey('option-save'), onPressed: _busy ? null : _save, child: Text(l10n.actionSave)),
      ],
    );
  }
}
