import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/app_footer.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/appointment.dart';
import '../../models/service_request.dart';
import '../../models/project_location.dart';
import '../../providers/auth_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../services/customer_api.dart';
import '../../services/requests_api.dart';
import '../request_form/engine/date_field.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/billing_widgets.dart';

StatusPill appointmentStatusPill(AppLocalizations l10n, AppointmentStatus status) => switch (status) {
      AppointmentStatus.angefragt => StatusPill(label: l10n.appointmentStatusAngefragt, tone: StatusTone.accent),
      AppointmentStatus.bestaetigt => StatusPill(label: l10n.appointmentStatusBestaetigt, tone: StatusTone.success),
      AppointmentStatus.erledigt => StatusPill(label: l10n.appointmentStatusErledigt, tone: StatusTone.ink),
      _ => StatusPill(label: l10n.appointmentStatusAbgesagt, tone: StatusTone.neutral),
    };

String appointmentTimeLabel(AppLocalizations l10n, Appointment a) =>
    l10n.appointmentTime(formatWeekdayDate(a.startsAt), formatTime(a.startsAt), formatTime(a.endsAt));

/// "Termine": upcoming first, then past / cancelled.
class AppointmentsPage extends StatelessWidget {
  const AppointmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AppointmentsApi>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.navAppointments),
          ContentWidth(
            verticalPadding: 32,
            maxWidth: 900,
            child: AsyncView<List<Appointment>>(
              load: api.list,
              builder: (context, all, reload) {
                if (all.isEmpty) return ErrorView(title: l10n.appointmentsEmpty, icon: Icons.event_outlined);
                final now = DateTime.now();
                final upcoming = all.where((a) => a.isOpen && a.endsAt.isAfter(now)).toList()
                  ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
                final other = all.where((a) => !upcoming.contains(a)).toList();
                final text = Theme.of(context).textTheme;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (upcoming.isNotEmpty) ...[
                      Text(l10n.appointmentsUpcoming, style: text.titleLarge),
                      const SizedBox(height: 12),
                      for (final a in upcoming) _AppointmentCard(appointment: a, onChanged: reload),
                    ],
                    if (other.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(l10n.appointmentsPast, style: text.titleLarge),
                      const SizedBox(height: 12),
                      for (final a in other) _AppointmentCard(appointment: a, onChanged: reload),
                    ],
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

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.appointment, required this.onChanged});

  final Appointment appointment;
  final VoidCallback onChanged;

  Future<void> _cancel(BuildContext context) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final api = context.read<AppointmentsApi>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.appointmentCancelTitle),
        content: Text(l10n.appointmentCancelText(appointmentTimeLabel(l10n, appointment))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.appointmentCancel)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await api.cancel(appointment.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.appointmentCancelled)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(l10n, e))));
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.palette.textMuted);
    final a = appointment;
    final cancellable = a.canCancelAt(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: ValueKey('appointment-${a.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.event_outlined),
                  const SizedBox(width: 8),
                  Expanded(child: Text(appointmentTimeLabel(l10n, a), style: text.titleMedium)),
                  appointmentStatusPill(l10n, a.status),
                ],
              ),
              const SizedBox(height: 6),
              if (a.requestTitle != null)
                Text('${a.requestTitle} · ${a.requestNumber}', style: muted)
              else if (a.requestId == null)
                Text(a.title, style: muted),
              if (a.employeeName != null) Text(l10n.appointmentEmployee(a.employeeName!), style: muted),
              if (a.notes != null) Text(a.notes!, style: muted),
              if (a.isOpen) ...[
                const SizedBox(height: 8),
                if (cancellable)
                  TextButton.icon(
                    onPressed: () => _cancel(context),
                    icon: const Icon(Icons.event_busy_outlined),
                    label: Text(l10n.appointmentCancel),
                  )
                else if (a.startsAt.isAfter(DateTime.now()))
                  Text(l10n.appointmentCancelTooLate, style: muted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Time windows a customer can ask for (server: Mon–Sat, 07–19 h, ≥ 1 h).
enum BookingWindow {
  morning(8, 12),
  midday(11, 15),
  afternoon(15, 19);

  const BookingWindow(this.fromHour, this.toHour);
  final int fromHour;
  final int toHour;
}

/// "Termin anfragen" for one request (`/termine/neu?anfrage=ID`).
class GuestInspectionPage extends StatefulWidget {
  const GuestInspectionPage({super.key});

  @override
  State<GuestInspectionPage> createState() => _GuestInspectionPageState();
}

class _GuestInspectionPageState extends State<GuestInspectionPage> {
  late final Map<String, TextEditingController> _fields;
  int? _serviceId;
  DateTime? _day;
  Map<String, String> _errors = {};
  String? _error;
  bool _sending = false;
  bool _sent = false;
  bool _preview = false;

  @override
  void initState() {
    super.initState();
    final selected = context.read<ProjectLocation>().value;
    _fields = {
      'name': TextEditingController(),
      'phone': TextEditingController(),
      'email': TextEditingController(),
      'street': TextEditingController(text: selected?.street),
      'zip': TextEditingController(text: selected?.zip),
      'city': TextEditingController(text: selected?.city),
      'notes': TextEditingController(),
    };
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _value(String key) => _fields[key]!.text.trim();

  Future<void> _submit() async {
    final t = context.l10n;
    setState(() {
      _error = null;
      _errors = {
        if (_serviceId == null) 'service_id': t.validationRequired,
        if (_day == null) 'starts_at': t.validationRequired,
        for (final id in ['name', 'phone', 'email', 'street', 'city'])
          if (_value(id).isEmpty) id: t.validationRequired,
        if (!RegExp(r'^\d{5}$').hasMatch(_value('zip'))) 'zip': t.validationZip,
      };
    });
    if (_errors.isNotEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final preview = await context.read<AppointmentsApi>().requestGuestInspection(
        serviceId: _serviceId!,
        day: _day!,
        address: (street: _value('street'), zip: _value('zip'), city: _value('city')),
        name: _value('name'),
        phone: _value('phone'),
        email: _value('email'),
        notes: _value('notes'),
      );
      if (mounted) setState(() {
        _sent = true;
        _preview = preview;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _errors = error.fieldErrors;
          _error = describeError(t, error);
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final p = context.palette;
    final german = Localizations.localeOf(context).languageCode == 'de';
    final catalog = context.watch<CatalogProvider>();
    final text = Theme.of(context).textTheme;
    final labels = [
      ('name', german ? 'Vor- und Nachname' : 'Full name', TextInputType.name, 190),
      ('phone', german ? 'Telefonnummer' : 'Phone number', TextInputType.phone, 40),
      ('email', german ? 'E-Mail-Adresse' : 'Email address', TextInputType.emailAddress, 190),
      ('street', t.formFieldStreet, TextInputType.streetAddress, 190),
      ('zip', t.formFieldZip, TextInputType.number, 5),
      ('city', t.formFieldCity, TextInputType.text, 100),
      ('notes', german ? 'Kurze Projektbeschreibung' : 'Short project description', TextInputType.multiline, 1000),
    ];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: german ? 'Besichtigung buchen' : 'Book an inspection',
            subtitle: german ? 'Kostenloser Termin vor Ort' : 'Free on-site appointment',
            leading: CircleAvatar(
              backgroundColor: p.accentSoft, foregroundColor: p.onAccentSoft,
              child: const Icon(Icons.calendar_month_outlined),
            ),
          ),
          ContentWidth(
            maxWidth: 768,
            verticalPadding: 12,
            child: _sent
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InfoBanner(
                        message: _preview
                            ? (german ? 'Vorschau abgeschlossen. Es wurde kein Termin versendet.'
                                : 'Preview complete. No appointment was sent.')
                            : t.bookSent,
                        icon: Icons.check_circle_outline,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(onPressed: () => context.go(AppRoutes.home), child: Text(t.backToHome)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null) InfoBanner(message: _error!, isError: true),
                      Text(german ? 'Dein Gewerk' : 'Your trade', style: text.titleSmall),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        key: const ValueKey('guest-inspection-service'),
                        isExpanded: true,
                        initialValue: _serviceId,
                        decoration: InputDecoration(
                          labelText: german ? 'Leistung auswählen' : 'Choose a service',
                          errorText: _errors['service_id'],
                        ),
                        items: [
                          for (final service in catalog.services)
                            DropdownMenuItem(value: service.id, child: Text(service.displayName)),
                        ],
                        onChanged: _sending ? null : (id) => setState(() => _serviceId = id),
                      ),
                      if (catalog.error != null)
                        TextButton(onPressed: () => catalog.load(force: true), child: Text(t.retry)),
                      const SizedBox(height: 12),
                      Text(german ? 'Wunschtermin' : 'Preferred date', style: text.titleSmall),
                      const SizedBox(height: 8),
                      _SelectableDay(
                        label: german ? 'Datum auswählen' : 'Choose a date',
                        value: _day,
                        first: today().add(const Duration(days: 1)),
                        errorText: _errors['starts_at'],
                        onChanged: (day) => setState(() => _day = day),
                      ),
                      const SizedBox(height: 12),
                      Text(german ? 'Kontaktdaten' : 'Contact details', style: text.titleSmall),
                      const SizedBox(height: 8),
                      for (final (id, label, input, length) in labels) ...[
                        TextField(
                          key: ValueKey('guest-inspection-$id'),
                          controller: _fields[id],
                          keyboardType: input,
                          maxLength: length,
                          minLines: id == 'notes' ? 3 : 1,
                          maxLines: id == 'notes' ? 5 : 1,
                          decoration: InputDecoration(labelText: label, errorText: _errors[id], counterText: ''),
                        ),
                        const SizedBox(height: 8),
                      ],
                      const SizedBox(height: 8),
                      InfoBanner(
                        message: german ? 'Kostenlos & unverbindlich' : 'Free & no obligation',
                        icon: Icons.verified_user_outlined,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const ValueKey('guest-inspection-submit'),
                        onPressed: _sending ? null : _submit,
                        child: Text(german ? 'Besichtigung anfragen' : 'Request inspection'),
                      ),
                    ],
                  ),
          ),
          const AppFooter(),
        ],
      ),
    );
  }
}

class BookAppointmentPage extends StatelessWidget {
  const BookAppointmentPage({super.key, this.requestId, this.inspection = false});

  final int? requestId;
  final bool inspection;

  @override
  Widget build(BuildContext context) {
    final id = requestId;
    if (id == null) return const _BookingForm(request: null, inspection: true);
    final api = context.read<RequestsApi>();
    return AsyncView<ServiceRequestDetail>(
      load: () => api.detail(id),
      builder: (context, request, _) => _BookingForm(request: request, inspection: inspection),
    );
  }
}

class _BookingForm extends StatefulWidget {
  const _BookingForm({required this.request, required this.inspection});

  final ServiceRequestDetail? request;
  final bool inspection;

  @override
  State<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<_BookingForm> {
  DateTime? _day;
  BookingWindow? _window;
  final _notes = TextEditingController();
  late final TextEditingController _street;
  late final TextEditingController _zip;
  late final TextEditingController _city;

  @override
  void initState() {
    super.initState();
    final selected = context.read<ProjectLocation>().value;
    final profile = context.read<AuthProvider>().user;
    _street = TextEditingController(text: selected?.street ?? profile?.street);
    _zip = TextEditingController(text: selected?.zip ?? profile?.zip);
    _city = TextEditingController(text: selected?.city ?? profile?.city);
  }
  Map<String, String> _errors = const {};
  String? _banner;
  bool _busy = false;

  static const _bookable = {RequestStatus.angenommen, RequestStatus.geplant, RequestStatus.inArbeit};

  @override
  void dispose() {
    _street.dispose();
    _zip.dispose();
    _city.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final standalone = widget.request == null;
    final address = (street: _street.text.trim(), zip: _zip.text.trim(), city: _city.text.trim());
    final errors = <String, String>{
      if (standalone && address.street.isEmpty) 'street': l10n.validationRequired,
      if (standalone && !RegExp(r'^\d{5}$').hasMatch(address.zip)) 'zip': l10n.validationZip,
      if (standalone && address.city.isEmpty) 'city': l10n.validationRequired,
      if (_day == null) 'starts_at': l10n.validationRequired,
      if (_window == null) 'window': l10n.bookChooseWindow,
    };
    setState(() {
      _errors = errors;
      _banner = null;
    });
    if (errors.isNotEmpty) return;

    final day = _day!;
    final start = DateTime(day.year, day.month, day.day, _window!.fromHour);
    final end = DateTime(day.year, day.month, day.day, _window!.toHour);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _busy = true);
    try {
      await context.read<AppointmentsApi>().request(
            requestId: widget.request?.id,
            address: standalone ? address : null,
            start: start,
            end: end,
            notes: _notes.text,
            inspection: widget.inspection,
          );
      messenger.showSnackBar(SnackBar(content: Text(l10n.bookSent)));
      router.go(AppRoutes.appointments);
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
    final first = today().add(const Duration(days: 1));
    final windows = {
      BookingWindow.morning: l10n.bookMorning,
      BookingWindow.midday: l10n.bookMidday,
      BookingWindow.afternoon: l10n.bookAfternoon,
    };
    final bookable = r == null || (widget.inspection
        ? const {RequestStatus.neu, RequestStatus.angebotErstellt}.contains(r.summary.status)
        : _bookable.contains(r.summary.status));
    final german = Localizations.localeOf(context).languageCode == 'de';
    final inspectionTitle = german
        ? 'Kostenlose Besichtigung vor Ort'
        : 'Free on-site inspection';

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: widget.inspection ? inspectionTitle : l10n.bookTitle, subtitle: r == null ? null : l10n.bookFor(r.number)),
          ContentWidth(
            verticalPadding: 32,
            maxWidth: 720,
            child: !bookable
                ? InfoBanner(message: widget.inspection
                    ? (german
                        ? 'Eine Besichtigung ist vor Annahme eines Angebots möglich.'
                        : 'An inspection is available before accepting an offer.')
                    : l10n.bookNotAvailable)
                : FormSection(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.bookHint, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.palette.textMuted)),
                        if (_banner != null) ...[
                          const SizedBox(height: 12),
                          InfoBanner(message: _banner!, icon: Icons.error_outline, isError: true),
                        ],
                        const SizedBox(height: 16),
                        if (r == null) ...[
                          for (final (id, label, controller, maxLength) in [
                            ('street', l10n.formFieldStreet, _street, 190),
                            ('zip', l10n.formFieldZip, _zip, 5),
                            ('city', l10n.formFieldCity, _city, 100),
                          ]) ...[
                            TextField(
                              key: ValueKey('inspection-$id'),
                              controller: controller,
                              maxLength: maxLength,
                              keyboardType: id == 'zip' ? TextInputType.number : TextInputType.streetAddress,
                              decoration: InputDecoration(labelText: label, errorText: _errors[id], counterText: ''),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                        _SelectableDay(
                          label: l10n.bookDate,
                          value: _day,
                          first: first,
                          errorText: _errors['starts_at'],
                          onChanged: (d) => setState(() {
                            _day = d;
                            _errors = Map.of(_errors)..remove('starts_at');
                          }),
                        ),
                        const SizedBox(height: 20),
                        Text(l10n.bookWindow, style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final MapEntry(key: w, value: label) in windows.entries)
                              ChoiceChip(
                                label: Text(label),
                                selected: _window == w,
                                onSelected: (_) => setState(() {
                                  _window = w;
                                  _errors = Map.of(_errors)..remove('window')..remove('ends_at');
                                }),
                              ),
                          ],
                        ),
                        for (final key in ['window', 'ends_at'])
                          if (_errors[key] != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(_errors[key]!, style: TextStyle(color: context.palette.error)),
                            ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _notes,
                          maxLength: 1000,
                          minLines: 2,
                          maxLines: 5,
                          decoration: InputDecoration(
                            labelText: l10n.bookNotes,
                            hintText: l10n.bookNotesHint,
                            errorText: _errors['notes'],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Align(
                          alignment: Breakpoints.isCompact(context) ? Alignment.center : Alignment.centerRight,
                          child: FilledButton(
                            key: const ValueKey('book-submit'),
                            onPressed: _busy ? null : _submit,
                            child: Text(l10n.bookSubmit),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Date field whose calendar offers Mon–Sat only.
class _SelectableDay extends StatelessWidget {
  const _SelectableDay({required this.label, required this.value, required this.first, required this.onChanged, this.errorText});

  final String label;
  final DateTime? value;
  final DateTime first;
  final ValueChanged<DateTime?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return DateField(
      key: const ValueKey('book-day'),
      label: label,
      value: value,
      errorText: errorText,
      firstDate: first,
      lastDate: today().add(const Duration(days: 365)),
      selectableDay: (d) => d.weekday != DateTime.sunday,
      onChanged: onChanged,
    );
  }
}
