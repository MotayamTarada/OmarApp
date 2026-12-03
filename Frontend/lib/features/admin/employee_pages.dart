import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/money.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/status_views.dart';
import '../../models/admin_calendar.dart';
import '../../services/admin_api.dart';
import '../appointments/appointment_pages.dart' show appointmentStatusPill;
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/billing_widgets.dart' show StatusPill;
import 'admin_scaffold.dart';

/// Calendar colours to choose from (yellow first: the brand colour).
const employeePalette = [
  Color(0xFFFFC400), Color(0xFFF57C00), Color(0xFFD32F2F), Color(0xFFC2185B), Color(0xFF6A1B9A),
  Color(0xFF1565C0), Color(0xFF00838F), Color(0xFF2E7D32), Color(0xFF5D4037), Color(0xFF455A64),
];

class _EmployeeAvatar extends StatelessWidget {
  const _EmployeeAvatar({required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    final e = employee;
    final fg = ThemeData.estimateBrightnessForColor(e.color) == Brightness.dark ? BrovialColors.white : BrovialColors.black;
    final initials = '${e.firstName.characters.firstOrNull ?? ''}${e.lastName.characters.firstOrNull ?? ''}'.toUpperCase();
    return CircleAvatar(
      backgroundColor: e.isActive ? e.color : BrovialColors.grey200,
      foregroundColor: e.isActive ? fg : BrovialColors.grey700,
      child: Text(initials),
    );
  }
}

// ---------------------------------------------------------------- list

/// Employees with filter active / inactive / all (`/admin/mitarbeiter`).
class AdminEmployeesPage extends StatefulWidget {
  const AdminEmployeesPage({super.key});

  @override
  State<AdminEmployeesPage> createState() => _AdminEmployeesPageState();
}

class _AdminEmployeesPageState extends State<AdminEmployeesPage> {
  EmployeeFilter _filter = EmployeeFilter.active;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    final labels = {
      EmployeeFilter.active: l10n.employeesFilterActive,
      EmployeeFilter.inactive: l10n.employeesFilterInactive,
      EmployeeFilter.all: l10n.employeesFilterAll,
    };
    return AdminScaffold(
      section: AdminSection.employees,
      title: l10n.adminNavEmployees,
      actions: [
        FilledButton.icon(
          key: const ValueKey('employee-new'),
          onPressed: () => context.go('/admin/mitarbeiter/neu'),
          icon: const Icon(Icons.person_add_alt_1),
          label: Text(l10n.employeesNew),
        ),
      ],
      child: AdminBody(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in EmployeeFilter.values)
                ChoiceChip(
                  key: ValueKey('employee-filter-${f.apiValue}'),
                  label: Text(labels[f]!),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                ),
            ],
          ),
          const SizedBox(height: 12),
          AsyncView<List<Employee>>(
            key: ValueKey(_filter),
            load: () => api.employees(filter: _filter),
            builder: (context, employees, _) {
              if (employees.isEmpty) return ErrorView(title: l10n.employeesEmpty, icon: Icons.badge_outlined);
              return Card(
                child: Column(
                  children: [
                    for (final e in employees)
                      ListTile(
                        key: ValueKey('employee-${e.id}'),
                        minTileHeight: 64,
                        leading: _EmployeeAvatar(employee: e),
                        title: Text(e.fullName),
                        subtitle: Text([
                          if (e.position != null) e.position!,
                          if (e.phone != null) e.phone!,
                          l10n.employeesUpcoming(e.upcomingCount),
                        ].join(' · ')),
                        trailing: Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (e.hasLogin) Tooltip(message: l10n.employeeHasLogin, child: const Icon(Icons.key_outlined, size: 18)),
                            if (!e.isActive)
                              StatusPill(label: l10n.employeesFilterInactive, background: BrovialColors.grey200, foreground: BrovialColors.grey700),
                          ],
                        ),
                        onTap: () => context.go('/admin/mitarbeiter/${e.id}'),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- form

class _EmployeeForm extends StatefulWidget {
  const _EmployeeForm({required this.initial, required this.submitLabel, required this.onSubmit});

  final Employee? initial;
  final String submitLabel;

  /// Sends the body; returns field errors and a message on failure.
  final Future<void> Function(Map<String, Object?> body) onSubmit;

  @override
  State<_EmployeeForm> createState() => _EmployeeFormState();
}

class _EmployeeFormState extends State<_EmployeeForm> {
  late final _first = TextEditingController(text: widget.initial?.firstName ?? '');
  late final _last = TextEditingController(text: widget.initial?.lastName ?? '');
  late final _position = TextEditingController(text: widget.initial?.position ?? '');
  late final _email = TextEditingController(text: widget.initial?.email ?? '');
  late final _phone = TextEditingController(text: widget.initial?.phone ?? '');
  late final _rate = TextEditingController(
    text: widget.initial?.hourlyRateCents == null ? '' : OfferMath.formatInput(widget.initial!.hourlyRateCents!, keepCents: true),
  );
  late Color _color = widget.initial?.color ?? employeePalette.first;
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_first, _last, _position, _email, _phone, _rate]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final errors = <String, String>{};
    if (_first.text.trim().isEmpty) errors['first_name'] = l10n.validationRequired;
    if (_last.text.trim().isEmpty) errors['last_name'] = l10n.validationRequired;
    final email = _email.text.trim();
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) errors['email'] = l10n.employeeEmailInvalid;
    final rate = _rate.text.trim().isEmpty ? null : OfferMath.parseHundredths(_rate.text);
    if (_rate.text.trim().isNotEmpty && (rate == null || rate > 999999)) errors['hourly_rate'] = l10n.employeeRateInvalid;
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
        'first_name': _first.text.trim(),
        'last_name': _last.text.trim(),
        'position': opt(_position),
        'email': email.isEmpty ? null : email,
        'phone': opt(_phone),
        'hourly_rate': rate == null ? null : rate / 100,
        'calendar_color': toHexColor(_color),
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
    final palette = [...employeePalette, if (!employeePalette.contains(_color)) _color];
    Widget field(String key, TextEditingController c, String label, {String? error, int max = 100, TextInputType? type}) => TextField(
          key: ValueKey('employee-$key'),
          controller: c,
          maxLength: max,
          keyboardType: type,
          decoration: InputDecoration(labelText: label, errorText: _errors[error ?? key] , counterText: '', errorMaxLines: 2),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_banner != null) ...[
          InfoBanner(key: const ValueKey('employee-banner'), message: _banner!, icon: Icons.error_outline, isError: true),
          const SizedBox(height: 12),
        ],
        FormSection(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final half = constraints.maxWidth < 560 ? constraints.maxWidth : (constraints.maxWidth - 16) / 2;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(width: half, child: field('first_name', _first, l10n.employeeFirstName)),
                  SizedBox(width: half, child: field('last_name', _last, l10n.employeeLastName)),
                  SizedBox(width: half, child: field('position', _position, l10n.employeePosition)),
                  SizedBox(width: half, child: field('hourly_rate', _rate, l10n.employeeHourlyRate, max: 10, type: const TextInputType.numberWithOptions(decimal: true))),
                  SizedBox(width: half, child: field('email', _email, l10n.employeeEmail, max: 190, type: TextInputType.emailAddress)),
                  SizedBox(width: half, child: field('phone', _phone, l10n.employeePhone, max: 40, type: TextInputType.phone)),
                  SizedBox(
                    width: constraints.maxWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.employeeColor, style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final c in palette)
                              Semantics(
                                button: true,
                                selected: c == _color,
                                label: l10n.employeeColorOption(toHexColor(c)),
                                excludeSemantics: true,
                                child: InkWell(
                                  key: ValueKey('employee-color-${toHexColor(c)}'),
                                  customBorder: const CircleBorder(),
                                  onTap: () => setState(() => _color = c),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: c,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: c == _color ? BrovialColors.black : BrovialColors.grey200, width: c == _color ? 3 : 1),
                                    ),
                                    child: c == _color
                                        ? Icon(Icons.check, color: ThemeData.estimateBrightnessForColor(c) == Brightness.dark ? BrovialColors.white : BrovialColors.black)
                                        : null,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (_errors['calendar_color'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(_errors['calendar_color']!, style: const TextStyle(color: BrovialColors.error)),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(key: const ValueKey('employee-save'), onPressed: _busy ? null : _submit, child: Text(widget.submitLabel)),
        ),
      ],
    );
  }
}

/// `/admin/mitarbeiter/neu`
class AdminNewEmployeePage extends StatelessWidget {
  const AdminNewEmployeePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AdminScaffold(
      section: AdminSection.employees,
      title: l10n.employeesNew,
      child: AdminBody(
        children: [
          _EmployeeForm(
            initial: null,
            submitLabel: l10n.employeesNew,
            onSubmit: (body) async {
              final router = GoRouter.of(context);
              final messenger = ScaffoldMessenger.of(context);
              final created = await context.read<AdminApi>().createEmployee(body);
              messenger.showSnackBar(SnackBar(content: Text(l10n.employeeCreated)));
              router.go('/admin/mitarbeiter/${created.id}');
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- detail

/// `/admin/mitarbeiter/:id`: edit, activate / deactivate, delete, upcoming appointments.
class AdminEmployeePage extends StatelessWidget {
  const AdminEmployeePage({super.key, required this.employeeId});

  final int employeeId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AdminApi>();
    return AsyncView<EmployeeDetail>(
      load: () => api.employee(employeeId),
      builder: (context, detail, reload) => _EmployeeDetailBody(key: ObjectKey(detail), detail: detail, reload: reload),
    );
  }
}

class _EmployeeDetailBody extends StatefulWidget {
  const _EmployeeDetailBody({super.key, required this.detail, required this.reload});

  final EmployeeDetail detail;
  final VoidCallback reload;

  @override
  State<_EmployeeDetailBody> createState() => _EmployeeDetailBodyState();
}

class _EmployeeDetailBodyState extends State<_EmployeeDetailBody> {
  bool _busy = false;
  String? _statusError;

  Employee get e => widget.detail.employee;

  Future<bool> _ask(String title, String text, {String? extra, required String action, bool danger = false}) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text),
            if (extra != null) ...[const SizedBox(height: 8), Text(extra, style: const TextStyle(fontWeight: FontWeight.w600))],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: BrovialColors.error, foregroundColor: BrovialColors.white) : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _setActive(bool active) async {
    final l10n = context.l10n;
    if (!active &&
        !await _ask(
          l10n.employeeDeactivateTitle,
          l10n.employeeDeactivateText(e.fullName),
          extra: e.hasLogin ? l10n.employeeDeactivateLogin : null,
          action: l10n.employeeDeactivate,
        )) {
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _statusError = null;
    });
    try {
      await context.read<AdminApi>().setEmployeeActive(e.id, active: active);
      messenger.showSnackBar(SnackBar(content: Text(active ? l10n.employeeActivated : l10n.employeeDeactivated)));
      widget.reload();
    } catch (err) {
      if (mounted) setState(() => _statusError = describeError(l10n, err));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    if (!await _ask(l10n.employeeDeleteTitle, l10n.employeeDeleteText(e.fullName), action: l10n.employeeDelete, danger: true)) return;
    if (!mounted) return;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await context.read<AdminApi>().deleteEmployee(e.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.employeeDeleted)));
      router.go('/admin/mitarbeiter');
    } catch (err) {
      if (mounted) setState(() => _statusError = describeError(l10n, err));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: BrovialColors.grey700);
    final upcoming = widget.detail.upcoming;

    return AdminScaffold(
      section: AdminSection.employees,
      title: e.fullName,
      actions: [
        if (!e.isActive) StatusPill(label: l10n.employeesFilterInactive, background: BrovialColors.grey200, foreground: BrovialColors.grey700),
        if (e.hasLogin) StatusPill(label: l10n.employeeHasLogin, background: BrovialColors.white, foreground: BrovialColors.black),
      ],
      child: AdminBody(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/admin/mitarbeiter'),
            icon: const Icon(Icons.arrow_back),
            label: Text(l10n.adminNavEmployees),
          ),
          const SizedBox(height: 8),
          _EmployeeForm(
            initial: e,
            submitLabel: l10n.employeeSave,
            onSubmit: (body) async {
              final messenger = ScaffoldMessenger.of(context);
              await context.read<AdminApi>().updateEmployee(e.id, body);
              messenger.showSnackBar(SnackBar(content: Text(l10n.employeeSaved)));
              widget.reload();
            },
          ),
          const SizedBox(height: 16),
          FormSection(
            title: l10n.employeeStatusTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.isActive ? l10n.employeeActiveInfo : l10n.employeeInactiveInfo, style: muted),
                if (_statusError != null) ...[
                  const SizedBox(height: 8),
                  InfoBanner(key: const ValueKey('employee-status-error'), message: _statusError!, icon: Icons.error_outline, isError: true),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (e.isActive)
                      OutlinedButton(key: const ValueKey('employee-deactivate'), onPressed: _busy ? null : () => _setActive(false), child: Text(l10n.employeeDeactivate))
                    else
                      FilledButton(key: const ValueKey('employee-activate'), onPressed: _busy ? null : () => _setActive(true), child: Text(l10n.employeeActivate)),
                    if (e.canDelete)
                      OutlinedButton(
                        key: const ValueKey('employee-delete'),
                        style: OutlinedButton.styleFrom(foregroundColor: BrovialColors.error, side: const BorderSide(color: BrovialColors.error)),
                        onPressed: _busy ? null : _delete,
                        child: Text(l10n.employeeDelete),
                      ),
                  ],
                ),
                if (!e.canDelete) ...[
                  const SizedBox(height: 8),
                  Text(l10n.employeeCannotDelete, style: text.bodySmall?.copyWith(color: BrovialColors.grey700)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          FormSection(
            title: l10n.employeeUpcomingTitle,
            child: upcoming.isEmpty
                ? Text(l10n.employeesUpcoming(0), style: muted)
                : Column(
                    children: [
                      for (final a in upcoming)
                        ListTile(
                          key: ValueKey('employee-appointment-${a.id}'),
                          contentPadding: EdgeInsets.zero,
                          title: Text(formatTimeRange(a.startsAt, a.endsAt)),
                          subtitle: Text([a.customerName, a.requestNumber, a.city].whereType<String>().join(' · ')),
                          trailing: appointmentStatusPill(l10n, a.status),
                          onTap: () => context.go('/admin/termine/${a.id}'),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
