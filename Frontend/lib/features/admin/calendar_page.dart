import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/status_views.dart';
import '../../models/admin_calendar.dart';
import '../../models/appointment.dart';
import '../../services/admin_api.dart';
import '../appointments/appointment_pages.dart' show appointmentStatusPill;
import 'admin_scaffold.dart';

enum CalendarView {
  month('monat'),
  week('woche'),
  list('liste');

  const CalendarView(this.queryValue);
  final String queryValue;

  static CalendarView? fromQuery(String? value) => values.where((v) => v.queryValue == value).firstOrNull;
}

/// Admin calendar (`/admin/termine?ansicht=monat|woche|liste&datum=YYYY-MM-DD`).
/// Month and week view from tablet width on; phones always get the agenda list.
class AdminCalendarPage extends StatefulWidget {
  const AdminCalendarPage({super.key, this.initialView, this.initialDate});

  final CalendarView? initialView;
  final DateTime? initialDate;

  @override
  State<AdminCalendarPage> createState() => _AdminCalendarPageState();
}

class _AdminCalendarPageState extends State<AdminCalendarPage> {
  late CalendarView _view = widget.initialView ?? CalendarView.week;
  late DateTime _anchor = widget.initialDate ?? today();
  int? _employeeId;
  bool _withCancelled = false;

  List<Employee> _employees = const [];
  List<AdminAppointment> _appointments = const [];
  bool _loading = true;
  Object? _error;
  int _loadToken = 0;
  ({DateTime from, DateTime to})? _loadedRange;

  @override
  void initState() {
    super.initState();
    context.read<AdminApi>().employees().then((list) {
      if (mounted) setState(() => _employees = list);
    }, onError: (_) {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final range = _range(_effectiveView);
    if (_loadedRange != range) _load();
  }

  CalendarView get _effectiveView => Breakpoints.isCompact(context) ? CalendarView.list : _view;

  ({DateTime from, DateTime to}) _range(CalendarView view) {
    if (view == CalendarView.month) {
      final first = DateTime(_anchor.year, _anchor.month, 1);
      final last = DateTime(_anchor.year, _anchor.month + 1, 0);
      final from = startOfWeek(first);
      final lastWeek = startOfWeek(last);
      return (from: from, to: DateTime(lastWeek.year, lastWeek.month, lastWeek.day + 6));
    }
    final from = startOfWeek(_anchor);
    return (from: from, to: DateTime(from.year, from.month, from.day + 6));
  }

  Future<void> _load() async {
    final range = _range(_effectiveView);
    final token = ++_loadToken;
    _loadedRange = range;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await context.read<AdminApi>().appointments(
            from: range.from,
            to: range.to,
            employeeId: _employeeId,
            withCancelled: _withCancelled,
          );
      if (!mounted || token != _loadToken) return;
      setState(() {
        _appointments = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _update(VoidCallback change) {
    setState(change);
    _load();
  }

  void _step(int direction) => _update(() {
        _anchor = _effectiveView == CalendarView.month
            ? DateTime(_anchor.year, _anchor.month + direction, 1)
            : DateTime(_anchor.year, _anchor.month, _anchor.day + 7 * direction);
      });

  void _openWeek(DateTime day) => _update(() {
        _view = CalendarView.week;
        _anchor = day;
      });

  String _rangeLabel(AppLocalizations l10n) {
    final view = _effectiveView;
    if (view == CalendarView.month) return formatMonthYear(_anchor);
    final r = _range(view);
    return l10n.calendarWeekLabel(isoWeekNumber(r.from), '${formatDayMonth(r.from)}–${formatDate(r.to)}');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final view = _effectiveView;
    final compact = Breakpoints.isCompact(context);

    final toolbar = Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!compact)
          SegmentedButton<CalendarView>(
            key: const ValueKey('cal-view'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: CalendarView.month, label: Text(l10n.calendarViewMonth), icon: const Icon(Icons.calendar_view_month)),
              ButtonSegment(value: CalendarView.week, label: Text(l10n.calendarViewWeek), icon: const Icon(Icons.calendar_view_week)),
              ButtonSegment(value: CalendarView.list, label: Text(l10n.calendarViewList), icon: const Icon(Icons.view_agenda_outlined)),
            ],
            selected: {view},
            onSelectionChanged: (s) => _update(() => _view = s.first),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(key: const ValueKey('cal-prev'), tooltip: l10n.calendarPrevious, onPressed: () => _step(-1), icon: const Icon(Icons.chevron_left)),
            OutlinedButton(key: const ValueKey('cal-today'), onPressed: () => _update(() => _anchor = today()), child: Text(l10n.calendarToday)),
            IconButton(key: const ValueKey('cal-next'), tooltip: l10n.calendarNext, onPressed: () => _step(1), icon: const Icon(Icons.chevron_right)),
          ],
        ),
        Text(_rangeLabel(l10n), key: const ValueKey('cal-range'), style: Theme.of(context).textTheme.titleMedium),
      ],
    );

    final filters = Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: compact ? double.infinity : 260,
          child: DropdownButtonFormField<int?>(
            key: const ValueKey('cal-employee'),
            initialValue: _employeeId,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.adminAppointmentEmployee, isDense: true),
            items: [
              DropdownMenuItem<int?>(value: null, child: Text(l10n.calendarAllEmployees)),
              for (final e in _employees)
                DropdownMenuItem<int?>(
                  value: e.id,
                  child: Row(children: [_ColorDot(color: e.color), const SizedBox(width: 8), Flexible(child: Text(e.fullName, overflow: TextOverflow.ellipsis))]),
                ),
            ],
            onChanged: (id) => _update(() => _employeeId = id),
          ),
        ),
        FilterChip(
          key: const ValueKey('cal-cancelled'),
          label: Text(l10n.calendarShowCancelled),
          selected: _withCancelled,
          onSelected: (v) => _update(() => _withCancelled = v),
        ),
      ],
    );

    Widget body;
    if (_error != null) {
      body = ErrorView(title: l10n.loadError, details: describeError(l10n, _error!), onRetry: _load);
    } else {
      final range = _range(view);
      body = switch (view) {
        CalendarView.month => _MonthView(anchor: _anchor, from: range.from, to: range.to, appointments: _appointments, onOpenDay: _openWeek),
        CalendarView.week => _WeekView(from: range.from, appointments: _appointments),
        CalendarView.list => _AgendaView(appointments: _appointments),
      };
    }

    return AdminScaffold(
      section: AdminSection.calendar,
      title: l10n.adminNavCalendar,
      child: AdminBody(
        children: [
          toolbar,
          const SizedBox(height: 12),
          filters,
          const SizedBox(height: 8),
          Text(l10n.calendarLegend, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.textMuted)),
          const SizedBox(height: 4),
          SizedBox(height: 4, child: _loading ? const LinearProgressIndicator() : null),
          const SizedBox(height: 8),
          body,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- styling

class _AppointmentStyle {
  _AppointmentStyle(this.background, this.foreground, this.border, {this.strike = false});

  /// Confirmed: filled in the employee color. Requested: outlined (still
  /// open). Done: muted. Cancelled: muted and struck through.
  factory _AppointmentStyle.of(BuildContext context, AdminAppointment a) {
    final p = context.palette;
    final color = a.employeeColor ?? p.textMuted;
    return switch (a.status) {
      AppointmentStatus.bestaetigt => _AppointmentStyle(color, _onColor(color), color),
      AppointmentStatus.angefragt => _AppointmentStyle(p.surfaceRaised, p.text, a.employeeColor ?? p.text),
      AppointmentStatus.erledigt => _AppointmentStyle(p.surfaceMuted, p.textMuted, p.border),
      _ => _AppointmentStyle(p.surfaceSubtle, p.textMuted, p.border, strike: true),
    };
  }

  final Color background;
  final Color foreground;
  final Color border;
  final bool strike;

  TextStyle text(TextStyle? base) => (base ?? const TextStyle()).copyWith(
        color: foreground,
        decoration: strike ? TextDecoration.lineThrough : null,
      );

  static Color _onColor(Color c) =>
      ThemeData.estimateBrightnessForColor(c) == Brightness.dark ? BrovialColors.white : BrovialColors.black;
}

String _semanticLabel(AppLocalizations l10n, AdminAppointment a) => [
      formatTimeRange(a.startsAt, a.endsAt),
      a.customerName ?? a.title,
      a.employeeName ?? l10n.calendarUnassigned,
      switch (a.status) {
        AppointmentStatus.angefragt => l10n.appointmentStatusAngefragt,
        AppointmentStatus.bestaetigt => l10n.appointmentStatusBestaetigt,
        AppointmentStatus.erledigt => l10n.appointmentStatusErledigt,
        _ => l10n.appointmentStatusAbgesagt,
      },
    ].join(', ');

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color});

  final Color color;
  static const double size = 12;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: context.palette.textSubtle)),
      );
}

// ---------------------------------------------------------------- month

class _MonthView extends StatelessWidget {
  const _MonthView({required this.anchor, required this.from, required this.to, required this.appointments, required this.onOpenDay});

  final DateTime anchor;
  final DateTime from;
  final DateTime to;
  final List<AdminAppointment> appointments;
  final ValueChanged<DateTime> onOpenDay;

  static const _visible = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final now = today();
    final weeks = (to.difference(from).inHours / 24).round() ~/ 7 + 1;

    Widget dayCell(DateTime day) {
      final items = appointments.where((a) => _sameDay(a.startsAt, day)).toList();
      final inMonth = day.month == anchor.month;
      final isToday = _sameDay(day, now);
      return Container(
        key: ValueKey('month-day-${formatApiDateTime(day).substring(0, 10)}'),
        constraints: const BoxConstraints(minHeight: 112),
        decoration: BoxDecoration(
          color: isToday ? context.palette.accentSoft : (inMonth ? context.palette.surfaceRaised : context.palette.surfaceSubtle),
          border: Border.all(color: context.palette.border, width: 0.5),
        ),
        padding: const EdgeInsets.all(4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () => onOpenDay(day),
                child: Semantics(
                  button: true,
                  label: l10n.calendarOpenDay(formatWeekdayDate(day)),
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Text(
                      '${day.day}',
                      style: text.labelLarge?.copyWith(
                        fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                        color: inMonth ? context.palette.text : context.palette.textSubtle,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            for (final a in items.take(_visible)) ...[
              _AppointmentChip(appointment: a),
              const SizedBox(height: 2),
            ],
            if (items.length > _visible)
              InkWell(
                onTap: () => onOpenDay(day),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(l10n.calendarMore(items.length - _visible), style: text.labelSmall),
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final name in weekdayShortNames)
              Expanded(child: Padding(padding: const EdgeInsets.all(4), child: Text(name, style: text.labelMedium, textAlign: TextAlign.center))),
          ],
        ),
        for (var w = 0; w < weeks; w++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var d = 0; d < 7; d++) Expanded(child: dayCell(DateTime(from.year, from.month, from.day + w * 7 + d))),
              ],
            ),
          ),
      ],
    );
  }
}

class _AppointmentChip extends StatelessWidget {
  const _AppointmentChip({required this.appointment});

  final AdminAppointment appointment;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final style = _AppointmentStyle.of(context, a);
    return Semantics(
      button: true,
      label: _semanticLabel(context.l10n, a),
      excludeSemantics: true,
      child: Material(
        color: style.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4), side: BorderSide(color: style.border, width: 1.5)),
        child: InkWell(
          key: ValueKey('cal-appointment-${a.id}'),
          onTap: () => context.go('/admin/termine/${a.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              '${formatTime(a.startsAt)} ${a.customerName ?? a.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style.text(Theme.of(context).textTheme.labelSmall),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- week

class _WeekView extends StatelessWidget {
  const _WeekView({required this.from, required this.appointments});

  final DateTime from;
  final List<AdminAppointment> appointments;

  static const double _hourHeight = 52;
  static const double _axisWidth = 48;

  /// Side-by-side lanes for overlapping appointments of one day.
  static Map<int, ({int lane, int lanes})> _lanes(List<AdminAppointment> items) {
    final result = <int, ({int lane, int lanes})>{};
    final sorted = [...items]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    var cluster = <AdminAppointment>[];
    var laneEnds = <DateTime>[];
    var clusterEnd = DateTime(0);
    final laneOf = <int, int>{};

    void flush() {
      for (final a in cluster) {
        result[a.id] = (lane: laneOf[a.id]!, lanes: laneEnds.length);
      }
      cluster = [];
      laneEnds = [];
    }

    for (final a in sorted) {
      if (cluster.isNotEmpty && !a.startsAt.isBefore(clusterEnd)) flush();
      var lane = laneEnds.indexWhere((end) => !a.startsAt.isBefore(end));
      if (lane == -1) {
        lane = laneEnds.length;
        laneEnds.add(a.endsAt);
      } else {
        laneEnds[lane] = a.endsAt;
      }
      laneOf[a.id] = lane;
      if (cluster.isEmpty || a.endsAt.isAfter(clusterEnd)) clusterEnd = a.endsAt;
      cluster.add(a);
    }
    if (cluster.isNotEmpty) flush();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final now = today();
    final days = [for (var d = 0; d < 7; d++) DateTime(from.year, from.month, from.day + d)];

    // 07–19 Uhr, widened to fit every appointment of the week.
    var firstHour = 7;
    var lastHour = 19;
    for (final a in appointments) {
      firstHour = math.min(firstHour, a.startsAt.hour);
      final endHour = _sameDay(a.endsAt, a.startsAt) ? a.endsAt.hour + (a.endsAt.minute > 0 ? 1 : 0) : 24;
      lastHour = math.max(lastHour, endHour);
    }
    final hours = lastHour - firstHour;
    final height = hours * _hourHeight;

    Widget dayColumn(DateTime day) {
      final items = appointments.where((a) => _sameDay(a.startsAt, day)).toList();
      final lanes = _lanes(items);
      final dayStart = DateTime(day.year, day.month, day.day, firstHour);
      return LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Container(
            key: ValueKey('week-day-${formatApiDateTime(day).substring(0, 10)}'),
            height: height,
            decoration: BoxDecoration(
              color: _sameDay(day, now) ? context.palette.accentSoft.withValues(alpha: 0.5) : null,
              border: Border(left: BorderSide(color: context.palette.border)),
            ),
            child: Stack(
              children: [
                for (var h = 0; h <= hours; h++)
                  Positioned(top: h * _hourHeight, left: 0, right: 0, child: Divider(height: 1, color: context.palette.surfaceMuted)),
                for (final a in items)
                  () {
                    final lane = lanes[a.id]!;
                    final dayEnd = DateTime(day.year, day.month, day.day, lastHour);
                    final end = a.endsAt.isAfter(dayEnd) ? dayEnd : a.endsAt;
                    final top = a.startsAt.difference(dayStart).inMinutes / 60 * _hourHeight;
                    final blockHeight = math.max(22.0, end.difference(a.startsAt).inMinutes / 60 * _hourHeight - 2);
                    final laneWidth = (width - 4) / lane.lanes;
                    return Positioned(
                      top: top,
                      left: 2 + lane.lane * laneWidth,
                      width: laneWidth - 2,
                      height: blockHeight,
                      child: _AppointmentBlock(appointment: a),
                    );
                  }(),
              ],
            ),
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(width: _axisWidth),
            for (final day in days)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  color: _sameDay(day, now) ? BrovialColors.highlight : null,
                  child: Text(
                    '${weekdayShortNames[day.weekday - 1]} ${formatDayMonth(day)}',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ),
        const Divider(height: 1),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _axisWidth,
              height: height,
              child: Stack(
                children: [
                  for (var h = 0; h < hours; h++)
                    Positioned(
                      top: h * _hourHeight + 2,
                      left: 0,
                      right: 6,
                      child: Text('${(firstHour + h).toString().padLeft(2, '0')}:00', textAlign: TextAlign.right, style: text.labelSmall?.copyWith(color: context.palette.textMuted)),
                    ),
                ],
              ),
            ),
            for (final day in days) Expanded(child: dayColumn(day)),
          ],
        ),
        if (appointments.isEmpty) ...[
          const SizedBox(height: 12),
          Text(l10n.calendarEmpty, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: context.palette.textMuted)),
        ],
      ],
    );
  }
}

class _AppointmentBlock extends StatelessWidget {
  const _AppointmentBlock({required this.appointment});

  final AdminAppointment appointment;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final style = _AppointmentStyle.of(context, a);
    final small = Theme.of(context).textTheme.labelSmall;
    return Semantics(
      button: true,
      label: _semanticLabel(context.l10n, a),
      excludeSemantics: true,
      child: Material(
        color: style.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6), side: BorderSide(color: style.border, width: 2)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('cal-appointment-${a.id}'),
          onTap: () => context.go('/admin/termine/${a.id}'),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${formatTime(a.startsAt)}–${formatTime(a.endsAt)}', maxLines: 1, overflow: TextOverflow.clip, style: style.text(small?.copyWith(fontWeight: FontWeight.w700))),
                Flexible(
                  child: Text(
                    [a.customerName ?? a.title, if (a.employeeName != null) a.employeeName!].join(' · '),
                    overflow: TextOverflow.clip,
                    style: style.text(small),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- agenda

class _AgendaView extends StatelessWidget {
  const _AgendaView({required this.appointments});

  final List<AdminAppointment> appointments;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    if (appointments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(l10n.calendarEmpty, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: context.palette.textMuted)),
      );
    }
    final now = today();
    final days = <DateTime, List<AdminAppointment>>{};
    for (final a in appointments) {
      days.putIfAbsent(DateTime(a.startsAt.year, a.startsAt.month, a.startsAt.day), () => []).add(a);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: day, value: items) in days.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Text(
              _sameDay(day, now) ? '${formatWeekdayDate(day)} · ${l10n.calendarToday}' : formatWeekdayDate(day),
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          for (final a in items) ...[
            _AgendaTile(appointment: a),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _AgendaTile extends StatelessWidget {
  const _AgendaTile({required this.appointment});

  final AdminAppointment appointment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final a = appointment;
    final text = Theme.of(context).textTheme;
    final style = _AppointmentStyle.of(context, a);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('cal-appointment-${a.id}'),
        onTap: () => context.go('/admin/termine/${a.id}'),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: a.employeeColor ?? context.palette.textSubtle),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatClockRange(a.startsAt, a.endsAt),
                              style: text.titleSmall?.copyWith(decoration: style.strike ? TextDecoration.lineThrough : null),
                            ),
                          ),
                          appointmentStatusPill(l10n, a.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text([a.customerName ?? a.title, if (a.city != null) a.city!].join(' · '), style: text.bodyMedium),
                      Text(
                        [a.employeeName ?? l10n.calendarUnassigned, if (a.requestNumber != null) a.requestNumber!].join(' · '),
                        style: text.bodySmall?.copyWith(color: context.palette.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
