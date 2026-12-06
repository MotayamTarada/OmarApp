import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/info_banner.dart';
import '../../models/admin.dart';
import '../../models/admin_calendar.dart';
import '../../models/appointment.dart';
import '../../services/admin_api.dart';
import '../appointments/appointment_pages.dart' show appointmentStatusPill;
import '../request_form/engine/date_field.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import 'admin_scaffold.dart';

/// Quarter hours 06:00–22:00 as minutes after midnight, plus [extra] (an existing odd time).
List<int> _quarterHours([Iterable<int> extra = const []]) =>
    ({for (var m = 6 * 60; m <= 22 * 60; m += 15) m, ...extra}.toList()..sort());

String _minutesLabel(int m) => '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

int _minutesOf(DateTime d) => d.hour * 60 + d.minute;

DateTime _at(DateTime day, int minutes) => DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);

/// Date, start, end and employee: the planning fields shared by the
/// appointment page and "Termin anlegen".
class _ScheduleFields extends StatelessWidget {
  const _ScheduleFields({
    required this.date,
    required this.start,
    required this.end,
    required this.employeeId,
    required this.employees,
    required this.errors,
    required this.onDate,
    required this.onStart,
    required this.onEnd,
    required this.onEmployee,
  });

  final DateTime date;
  final int start;
  final int end;
  final int? employeeId;

  /// Selectable employees (id → name, color).
  final List<({int id, String name, Color color})> employees;
  final Map<String, String> errors;
  final ValueChanged<DateTime> onDate;
  final ValueChanged<int> onStart;
  final ValueChanged<int> onEnd;
  final ValueChanged<int?> onEmployee;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 560;
        double w(double wide) => narrow ? constraints.maxWidth : wide;
        final times = _quarterHours([start, end]);
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: w(220),
              child: DateField(
                key: const ValueKey('appt-date'),
                label: l10n.adminFieldDate,
                value: date,
                allowClear: false,
                firstDate: DateTime(today().year - 1),
                lastDate: today().add(const Duration(days: 730)),
                errorText: errors['starts_at'],
                onChanged: (d) => d == null ? null : onDate(d),
              ),
            ),
            SizedBox(
              width: narrow ? (constraints.maxWidth - 12) / 2 : 120,
              child: DropdownButtonFormField<int>(
                key: const ValueKey('appt-start'),
                initialValue: start,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: InputDecoration(labelText: l10n.adminFieldStart),
                items: [for (final m in times) DropdownMenuItem(value: m, child: Text(_minutesLabel(m)))],
                onChanged: (m) => m == null ? null : onStart(m),
              ),
            ),
            SizedBox(
              width: narrow ? (constraints.maxWidth - 12) / 2 : 120,
              child: DropdownButtonFormField<int>(
                key: const ValueKey('appt-end'),
                initialValue: end,
                isExpanded: true,
                menuMaxHeight: 320,
                decoration: InputDecoration(labelText: l10n.adminFieldEnd, errorText: errors['ends_at'], errorMaxLines: 3),
                items: [for (final m in times) DropdownMenuItem(value: m, child: Text(_minutesLabel(m)))],
                onChanged: (m) => m == null ? null : onEnd(m),
              ),
            ),
            SizedBox(
              width: w(280),
              child: DropdownButtonFormField<int?>(
                key: const ValueKey('appt-employee'),
                initialValue: employeeId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.adminAppointmentEmployee, errorText: errors['employee_id'], errorMaxLines: 3),
                items: [
                  DropdownMenuItem<int?>(value: null, child: Text(l10n.calendarUnassigned)),
                  for (final e in employees)
                    DropdownMenuItem<int?>(
                      value: e.id,
                      child: Row(
                        children: [
                          Container(width: 12, height: 12, decoration: BoxDecoration(color: e.color, shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Flexible(child: Text(e.name, overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                    ),
                ],
                onChanged: onEmployee,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Calendar color of an assigned employee whose color is unknown (neutral grey).
const _noEmployeeColor = Color(0xFF8A8A84);

List<({int id, String name, Color color})> _employeeOptions(List<Employee> active, AdminAppointment? current) {
  final options = [for (final e in active) (id: e.id, name: e.fullName, color: e.color)];
  // Keep an (inactive) employee that is already assigned selectable.
  if (current?.employeeId != null && options.every((o) => o.id != current!.employeeId)) {
    options.add((id: current!.employeeId!, name: current.employeeName ?? '#${current.employeeId}', color: current.employeeColor ?? _noEmployeeColor));
  }
  return options;
}

// ---------------------------------------------------------------- detail

/// One appointment (`/admin/termine/:id`): details, planning, status actions.
class AdminAppointmentPage extends StatelessWidget {
  const AdminAppointmentPage({super.key, required this.appointmentId});

  final int appointmentId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AdminApi>();
    return AsyncView<({AdminAppointment appointment, List<Employee> employees})>(
      load: () async {
        final results = await Future.wait([api.appointment(appointmentId), api.employees()]);
        return (appointment: results[0] as AdminAppointment, employees: results[1] as List<Employee>);
      },
      builder: (context, data, reload) => _AppointmentEditor(
        key: ObjectKey(data.appointment),
        appointment: data.appointment,
        employees: data.employees,
        reload: reload,
      ),
    );
  }
}

class _AppointmentEditor extends StatefulWidget {
  const _AppointmentEditor({super.key, required this.appointment, required this.employees, required this.reload});

  final AdminAppointment appointment;
  final List<Employee> employees;
  final VoidCallback reload;

  @override
  State<_AppointmentEditor> createState() => _AppointmentEditorState();
}

class _AppointmentEditorState extends State<_AppointmentEditor> {
  late DateTime _date;
  late int _start;
  late int _end;
  int? _employeeId;
  late final TextEditingController _notes;
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  AdminAppointment get a => widget.appointment;

  @override
  void initState() {
    super.initState();
    _date = DateTime(a.startsAt.year, a.startsAt.month, a.startsAt.day);
    _start = _minutesOf(a.startsAt);
    _end = _sameDayEnd ? _minutesOf(a.endsAt) : 24 * 60 - 15;
    _employeeId = a.employeeId;
    _notes = TextEditingController(text: a.notes ?? '')..addListener(() => setState(() {}));
  }

  bool get _sameDayEnd => a.endsAt.year == a.startsAt.year && a.endsAt.month == a.startsAt.month && a.endsAt.day == a.startsAt.day;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  bool get _timeChanged => _at(_date, _start) != a.startsAt || _at(_date, _end) != a.endsAt;

  /// Only the fields that differ from the saved appointment.
  Map<String, Object?> get _changes => {
        if (_timeChanged) ...{'starts_at': formatApiDateTime(_at(_date, _start)), 'ends_at': formatApiDateTime(_at(_date, _end))},
        if (_employeeId != a.employeeId) 'employee_id': _employeeId,
        if (_notes.text.trim() != (a.notes ?? '')) 'notes': _notes.text.trim(),
      };

  Future<void> _run(Map<String, Object?> body, String success, {String? confirmTitle, String? confirmText, String? warning}) async {
    final l10n = context.l10n;
    if (_end <= _start) {
      setState(() {
        _errors = {'ends_at': l10n.adminEndBeforeStart};
        _banner = l10n.formErrorSummary;
      });
      return;
    }
    if (confirmTitle != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(confirmTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(confirmText ?? ''),
              if (warning != null) ...[
                const SizedBox(height: 8),
                Text(warning, style: TextStyle(color: context.palette.error, fontWeight: FontWeight.w600)),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.confirm)),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _errors = const {};
      _banner = null;
    });
    try {
      await context.read<AdminApi>().updateAppointment(a.id, body);
      messenger.showSnackBar(SnackBar(content: Text(success)));
      widget.reload();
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
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: context.palette.textMuted);
    final when = formatTimeRange(_at(_date, _start), _at(_date, _end));
    final changes = _changes;
    final canComplete = a.canCompleteAt(DateTime.now());

    final info = FormSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatTimeRange(a.startsAt, a.endsAt), key: const ValueKey('appt-when'), style: text.titleMedium),
          const SizedBox(height: 8),
          if (a.customerName != null) Text(a.customerName!, style: text.bodyLarge),
          if (a.customerPhone != null) SelectableText(a.customerPhone!),
          if (a.customerEmail != null) SelectableText(a.customerEmail!),
          if (a.address != null) ...[
            const SizedBox(height: 8),
            Text(l10n.adminAppointmentAddress, style: text.labelLarge),
            Text(a.address!),
          ],
          if (a.requestId != null) ...[
            const SizedBox(height: 8),
            Text(l10n.adminAppointmentRequest, style: text.labelLarge),
            InkWell(
              key: const ValueKey('appt-request'),
              onTap: () => context.go('/admin/anfragen/${a.requestId}'),
              child: Text(
                [a.requestNumber, a.requestTitle].whereType<String>().join(' · '),
                style: const TextStyle(decoration: TextDecoration.underline),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(l10n.adminAppointmentEmployee, style: text.labelLarge),
          Text(a.employeeName ?? l10n.calendarUnassigned, style: a.employeeName == null ? muted : null),
        ],
      ),
    );

    final notesField = TextField(
      key: const ValueKey('appt-notes'),
      controller: _notes,
      minLines: 2,
      maxLines: 5,
      maxLength: 1000,
      decoration: InputDecoration(labelText: l10n.adminAppointmentNotes, errorText: _errors['notes'], counterText: ''),
    );

    final planning = a.isOpen
        ? FormSection(
            title: l10n.adminPlanning,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ScheduleFields(
                  date: _date,
                  start: _start,
                  end: _end,
                  employeeId: _employeeId,
                  employees: _employeeOptions(widget.employees, a),
                  errors: _errors,
                  onDate: (d) => setState(() => _date = d),
                  onStart: (m) => setState(() {
                    final duration = _end - _start;
                    _start = m;
                    if (_end <= _start) _end = (_start + (duration > 0 ? duration : 60)).clamp(0, 24 * 60 - 15);
                  }),
                  onEnd: (m) => setState(() => _end = m),
                  onEmployee: (id) => setState(() => _employeeId = id),
                ),
                const SizedBox(height: 16),
                notesField,
                const SizedBox(height: 8),
                Text(l10n.adminRescheduleHint, style: text.bodySmall?.copyWith(color: context.palette.textMuted)),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    key: const ValueKey('appt-save'),
                    onPressed: _busy || changes.isEmpty ? null : () => _run(changes, l10n.adminAppointmentSaved),
                    child: Text(l10n.adminSaveChanges),
                  ),
                ),
              ],
            ),
          )
        : FormSection(
            title: l10n.adminAppointmentNotes,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.adminAppointmentClosed, style: muted),
                const SizedBox(height: 12),
                notesField,
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    key: const ValueKey('appt-save'),
                    onPressed: _busy || changes.isEmpty ? null : () => _run({'notes': _notes.text.trim()}, l10n.adminAppointmentSaved),
                    child: Text(l10n.adminSaveNotes),
                  ),
                ),
              ],
            ),
          );

    final actions = <Widget>[
      if (a.status == AppointmentStatus.angefragt)
        FilledButton.icon(
          key: const ValueKey('appt-confirm'),
          onPressed: _busy
              ? null
              : () => _run(
                    {...changes, 'status': 'bestaetigt'},
                    l10n.adminAppointmentConfirmed,
                    confirmTitle: l10n.adminConfirmAppointment,
                    confirmText: l10n.adminConfirmAppointmentText(when),
                    warning: _employeeId == null ? l10n.adminNoEmployeeWarning : null,
                  ),
          icon: const Icon(Icons.event_available),
          label: Text(l10n.adminConfirmAppointment),
        ),
      if (a.status == AppointmentStatus.bestaetigt)
        FilledButton.icon(
          key: const ValueKey('appt-complete'),
          onPressed: _busy || !canComplete
              ? null
              : () => _run(
                    {'status': 'erledigt'},
                    l10n.adminAppointmentCompleted,
                    confirmTitle: l10n.adminCompleteAppointment,
                    confirmText: l10n.adminCompleteAppointmentText(formatTimeRange(a.startsAt, a.endsAt)),
                  ),
          icon: const Icon(Icons.task_alt),
          label: Text(l10n.adminCompleteAppointment),
        ),
      if (a.isOpen)
        OutlinedButton(
          key: const ValueKey('appt-cancel'),
          style: OutlinedButton.styleFrom(foregroundColor: context.palette.error, side: BorderSide(color: context.palette.error)),
          onPressed: _busy
              ? null
              : () => _run(
                    {'status': 'abgesagt'},
                    l10n.adminAppointmentCancelled,
                    confirmTitle: l10n.adminCancelAppointment,
                    confirmText: l10n.adminCancelAppointmentText(formatTimeRange(a.startsAt, a.endsAt)),
                  ),
          child: Text(l10n.adminCancelAppointment),
        ),
    ];

    return AdminScaffold(
      section: AdminSection.calendar,
      title: a.title,
      actions: [appointmentStatusPill(l10n, a.status)],
      child: AdminBody(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/admin/termine?datum=${formatApiDateTime(a.startsAt).substring(0, 10)}'),
            icon: const Icon(Icons.arrow_back),
            label: Text(l10n.adminNavCalendar),
          ),
          if (_banner != null) ...[
            const SizedBox(height: 8),
            InfoBanner(key: const ValueKey('appt-banner'), message: _banner!, icon: Icons.error_outline, isError: true),
          ],
          const SizedBox(height: 8),
          info,
          const SizedBox(height: 16),
          planning,
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(alignment: WrapAlignment.end, spacing: 12, runSpacing: 12, children: actions),
            if (a.status == AppointmentStatus.bestaetigt && !canComplete) ...[
              const SizedBox(height: 8),
              Text(l10n.adminCompleteNotYet, textAlign: TextAlign.right, style: text.bodySmall?.copyWith(color: context.palette.textMuted)),
            ],
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- new

/// "Termin anlegen" for a request (`/admin/termine/neu?anfrage=:id`).
class AdminNewAppointmentPage extends StatelessWidget {
  const AdminNewAppointmentPage({super.key, required this.requestId});

  final int requestId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<AdminApi>();
    return AsyncView<({AdminRequestDetail request, List<Employee> employees})>(
      load: () async {
        final results = await Future.wait([api.request(requestId), api.employees()]);
        return (request: results[0] as AdminRequestDetail, employees: results[1] as List<Employee>);
      },
      builder: (context, data, _) => _NewAppointmentForm(request: data.request, employees: data.employees),
    );
  }
}

class _NewAppointmentForm extends StatefulWidget {
  const _NewAppointmentForm({required this.request, required this.employees});

  final AdminRequestDetail request;
  final List<Employee> employees;

  @override
  State<_NewAppointmentForm> createState() => _NewAppointmentFormState();
}

class _NewAppointmentFormState extends State<_NewAppointmentForm> {
  late DateTime _date;
  int _start = 8 * 60;
  int _end = 12 * 60;
  int? _employeeId;
  bool _proposal = false;
  late final TextEditingController _title;
  final _notes = TextEditingController();
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final r = widget.request.request;
    final preferred = r.summary.preferredDate;
    var day = preferred != null && preferred.isAfter(today()) ? preferred : today().add(const Duration(days: 1));
    if (day.weekday == DateTime.sunday) day = day.add(const Duration(days: 1));
    _date = day;
    _title = TextEditingController(text: 'Termin ${r.number}');
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final errors = <String, String>{
      if (_title.text.trim().isEmpty) 'title': l10n.validationRequired,
      if (_end <= _start) 'ends_at': l10n.adminEndBeforeStart,
    };
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _banner = l10n.formErrorSummary;
      });
      return;
    }
    final api = context.read<AdminApi>();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _errors = const {};
      _banner = null;
    });
    try {
      final created = await api.createAppointment({
        'request_id': widget.request.request.id,
        'starts_at': formatApiDateTime(_at(_date, _start)),
        'ends_at': formatApiDateTime(_at(_date, _end)),
        'employee_id': _employeeId,
        'status': _proposal ? 'angefragt' : 'bestaetigt',
        'title': _title.text.trim(),
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
      });
      messenger.showSnackBar(SnackBar(content: Text(l10n.adminAppointmentCreated)));
      router.go('/admin/termine/${created.id}');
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
    final r = widget.request;
    return AdminScaffold(
      section: AdminSection.calendar,
      title: l10n.adminNewAppointment,
      child: AdminBody(
        children: [
          TextButton.icon(
            onPressed: () => context.go('/admin/anfragen/${r.request.id}'),
            icon: const Icon(Icons.arrow_back),
            label: Text(l10n.adminNewAppointmentFor(r.request.number, r.customer?.fullName ?? '')),
          ),
          if (_banner != null) ...[
            const SizedBox(height: 8),
            InfoBanner(key: const ValueKey('appt-banner'), message: _banner!, icon: Icons.error_outline, isError: true),
          ],
          const SizedBox(height: 8),
          FormSection(
            title: l10n.adminPlanning,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const ValueKey('appt-title'),
                  controller: _title,
                  maxLength: 200,
                  decoration: InputDecoration(labelText: l10n.adminAppointmentTitleField, errorText: _errors['title'], counterText: ''),
                ),
                const SizedBox(height: 12),
                _ScheduleFields(
                  date: _date,
                  start: _start,
                  end: _end,
                  employeeId: _employeeId,
                  employees: _employeeOptions(widget.employees, null),
                  errors: _errors,
                  onDate: (d) => setState(() => _date = d),
                  onStart: (m) => setState(() {
                    final duration = _end - _start;
                    _start = m;
                    if (_end <= _start) _end = (_start + (duration > 0 ? duration : 60)).clamp(0, 24 * 60 - 15);
                  }),
                  onEnd: (m) => setState(() => _end = m),
                  onEmployee: (id) => setState(() => _employeeId = id),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('appt-notes'),
                  controller: _notes,
                  minLines: 2,
                  maxLines: 5,
                  maxLength: 1000,
                  decoration: InputDecoration(labelText: l10n.adminAppointmentNotes, errorText: _errors['notes'], counterText: ''),
                ),
                SwitchListTile(
                  key: const ValueKey('appt-proposal'),
                  contentPadding: EdgeInsets.zero,
                  value: _proposal,
                  onChanged: (v) => setState(() => _proposal = v),
                  title: Text(l10n.adminAppointmentAsProposal),
                  subtitle: Text(_proposal ? l10n.adminAppointmentAsProposal : l10n.adminAppointmentAsConfirmed),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              key: const ValueKey('appt-create'),
              onPressed: _busy ? null : _save,
              icon: const Icon(Icons.event),
              label: Text(l10n.adminNewAppointment),
            ),
          ),
        ],
      ),
    );
  }
}
