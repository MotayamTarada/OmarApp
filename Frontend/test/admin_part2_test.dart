import 'package:brovial/core/formatting.dart';
import 'package:brovial/features/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens a dropdown and picks the item with [label], scrolling the menu if needed
/// (menu items are built lazily).
Future<void> pick(WidgetTester tester, String key, String label) async {
  await tapVisible(tester, find.byKey(ValueKey(key)));
  final menu = find.byType(Scrollable).last;
  for (final dy in [200.0, -200.0]) {
    for (var i = 0; i < 30 && find.text(label).evaluate().isEmpty; i++) {
      await tester.drag(menu, Offset(0, dy));
      await tester.pumpAndSettle();
    }
  }
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void noLayoutErrors(WidgetTester tester, String where) =>
    expect(tester.takeException(), isNull, reason: 'layout error at: $where');

Future<TestApp> openAdmin(WidgetTester tester, String path, FakeBackend backend, {Size size = desktopSize}) =>
    pumpBrovialApp(tester, backend: backend, initialLocation: path, storedToken: 'token-admin', size: size);

String dayKey(DateTime d) => formatApiDateTime(d).substring(0, 10);

/// Wednesday of the current week, so week and month view both show it.
DateTime get wednesday => startOfWeek(today()).add(const Duration(days: 2));

DateTime at(DateTime day, int hour, [int minute = 0]) => DateTime(day.year, day.month, day.day, hour, minute);

void main() {
  group('Date helpers', () {
    test('ISO week numbers and week start', () {
      expect(isoWeekNumber(DateTime(2026, 12, 3)), 49);
      expect(isoWeekNumber(DateTime(2027, 1, 1)), 53); // belongs to 2026's last week
      expect(isoWeekNumber(DateTime(2027, 1, 4)), 1);
      expect(isoWeekNumber(DateTime(2026, 3, 30)), 14); // across the DST change
      expect(startOfWeek(DateTime(2026, 12, 3)), DateTime(2026, 11, 30));
      expect(formatMonthYear(DateTime(2026, 3, 1)), 'März 2026');
      expect(formatTimeRange(DateTime(2026, 12, 2, 8), DateTime(2026, 12, 2, 12)), 'Mi., 02.12.2026, 08:00–12:00 Uhr');
      expect(formatApiDateTime(DateTime(2026, 12, 2, 8, 5)), '2026-12-02T08:05');
    });
  });

  group('Calendar', () {
    FakeBackend seeded() => FakeBackend()
      ..seedRequest(status: 'angenommen')
      ..seedAdminAppointment(start: at(wednesday, 8), end: at(wednesday, 12), employeeId: 2)
      ..seedAdminAppointment(start: at(wednesday, 9), end: at(wednesday, 11), employeeId: 3, status: 'angefragt')
      ..seedAdminAppointment(start: at(wednesday, 14), end: at(wednesday, 16), employeeId: 2, status: 'abgesagt');

    testWidgets('phone: agenda list grouped by day, no month/week switch', (tester) async {
      await openAdmin(tester, '/admin/termine', seeded(), size: phoneSize);
      expect(find.byKey(const ValueKey('cal-view')), findsNothing);
      expect(find.textContaining(formatWeekdayDate(wednesday)), findsOneWidget);
      expect(find.byKey(const ValueKey('cal-appointment-1')), findsOneWidget);
      expect(find.text('08:00–12:00 Uhr'), findsOneWidget);
      expect(find.text('Max Mustermann · Berlin'), findsNWidgets(2));
      expect(find.text('Sabine K. · BR-2026-000001'), findsOneWidget);
      expect(find.byKey(const ValueKey('cal-appointment-3')), findsNothing, reason: 'cancelled ones are hidden by default');
      noLayoutErrors(tester, 'agenda phone');

      await tapVisible(tester, find.byKey(const ValueKey('cal-appointment-1')));
      expect(find.byKey(const ValueKey('appt-when')), findsOneWidget);
      noLayoutErrors(tester, 'appointment phone');
    });

    for (final (label, size) in [('tablet', tabletSize), ('desktop', desktopSize)]) {
      testWidgets('week view places blocks per day and side by side when they overlap ($label)', (tester) async {
        await openAdmin(tester, '/admin/termine', seeded(), size: size);
        final day = find.byKey(ValueKey('week-day-${dayKey(wednesday)}'));
        final a = find.descendant(of: day, matching: find.byKey(const ValueKey('cal-appointment-1')));
        final b = find.descendant(of: day, matching: find.byKey(const ValueKey('cal-appointment-2')));
        expect(a, findsOneWidget);
        expect(b, findsOneWidget);
        final ra = tester.getRect(a);
        final rb = tester.getRect(b);
        expect(ra.right <= rb.left || rb.right <= ra.left, isTrue, reason: 'overlapping appointments get their own lanes');
        expect(ra.height, greaterThan(rb.height), reason: '4 h block is taller than a 2 h block');
        expect(find.textContaining('KW ${isoWeekNumber(wednesday)} · '), findsOneWidget);
        noLayoutErrors(tester, 'week $label');

        await tapVisible(tester, find.text('Monat'));
        expect(find.text(formatMonthYear(today())), findsOneWidget);
        expect(find.descendant(of: find.byKey(ValueKey('month-day-${dayKey(wednesday)}')), matching: find.byKey(const ValueKey('cal-appointment-1'))), findsOneWidget);
        noLayoutErrors(tester, 'month $label');

        await tapVisible(tester, find.byKey(const ValueKey('cal-next')));
        final next = DateTime(today().year, today().month + 1, 1);
        expect(find.text(formatMonthYear(next)), findsOneWidget);
        await tapVisible(tester, find.byKey(const ValueKey('cal-today')));
        expect(find.text(formatMonthYear(today())), findsOneWidget);

        await tapVisible(tester, find.text('Liste'));
        expect(find.textContaining(formatWeekdayDate(wednesday)), findsOneWidget);
        noLayoutErrors(tester, 'list $label');
      });
    }

    testWidgets('month view shows 3 per day and "+N weitere" opens the week', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'angenommen');
      for (var h = 7; h < 12; h++) {
        backend.seedAdminAppointment(start: at(wednesday, h), end: at(wednesday, h + 1), employeeId: 2);
      }
      await openAdmin(tester, '/admin/termine?ansicht=monat', backend);
      expect(find.text('+2 weitere'), findsOneWidget);
      await tapVisible(tester, find.text('+2 weitere'));
      expect(find.byKey(ValueKey('week-day-${dayKey(wednesday)}')), findsOneWidget);
      expect(find.byKey(const ValueKey('cal-appointment-5')), findsOneWidget);
    });

    testWidgets('employee filter and "Abgesagte anzeigen" reload with the right query', (tester) async {
      final backend = seeded();
      await openAdmin(tester, '/admin/termine?ansicht=liste', backend);
      expect(backend.requests.last.url.queryParameters['cancelled'], '0');

      await pick(tester, 'cal-employee', 'Ahmet Yilmaz');
      expect(backend.requests.last.url.queryParameters['employee_id'], '3');
      expect(find.byKey(const ValueKey('cal-appointment-1')), findsNothing);
      expect(find.byKey(const ValueKey('cal-appointment-2')), findsOneWidget);

      await pick(tester, 'cal-employee', 'Alle Mitarbeiter');
      await tapVisible(tester, find.byKey(const ValueKey('cal-cancelled')));
      expect(backend.requests.last.url.queryParameters.containsKey('cancelled'), isFalse);
      expect(find.byKey(const ValueKey('cal-appointment-3')), findsOneWidget);
      expect(find.text('Abgesagt'), findsWidgets);
    });

    testWidgets('customers cannot open the calendar', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/admin/termine', storedToken: 'token-customer');
      expect(find.byType(HomePage), findsOneWidget);
    });
  });

  group('Appointment: confirm, reschedule, complete, cancel', () {
    final tomorrow = today().add(const Duration(days: 1));

    testWidgets('confirm a requested slot with an employee', (tester) async {
      final backend = FakeBackend()
        ..seedRequest(status: 'angenommen')
        ..seedAdminAppointment(start: at(tomorrow, 8), end: at(tomorrow, 12), status: 'angefragt');
      await openAdmin(tester, '/admin/termine/1', backend);
      expect(find.text('Angefragt'), findsOneWidget);
      expect(find.text('Nicht zugewiesen'), findsWidgets);

      await pick(tester, 'appt-employee', 'Sabine Krüger');
      await tapVisible(tester, find.byKey(const ValueKey('appt-confirm')));
      expect(find.text('Der Termin ${formatTimeRange(at(tomorrow, 8), at(tomorrow, 12))} wird bestätigt. Der Kunde wird benachrichtigt.'), findsOneWidget);
      expect(find.text('Es ist noch kein Mitarbeiter zugewiesen.'), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      await tester.pumpAndSettle();

      expect(backend.appointmentUpdates.single.body, {'employee_id': 2, 'status': 'bestaetigt'});
      expect(find.text('Termin bestätigt.'), findsOneWidget);
      expect(find.text('Bestätigt'), findsOneWidget);
      expect(find.text('Sabine K.'), findsOneWidget);
    });

    testWidgets('confirming without an employee warns first', (tester) async {
      final backend = FakeBackend()
        ..seedRequest(status: 'angenommen')
        ..seedAdminAppointment(start: at(tomorrow, 8), end: at(tomorrow, 12), status: 'angefragt');
      await openAdmin(tester, '/admin/termine/1', backend, size: phoneSize);
      await tapVisible(tester, find.byKey(const ValueKey('appt-confirm')));
      expect(find.text('Es ist noch kein Mitarbeiter zugewiesen.'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(backend.appointmentUpdates, isEmpty);
      noLayoutErrors(tester, 'appointment phone');
    });

    testWidgets('double booking: the German conflict message and the field error', (tester) async {
      final backend = FakeBackend()
        ..seedRequest(status: 'angenommen')
        ..seedAdminAppointment(start: at(tomorrow, 8), end: at(tomorrow, 12), status: 'angefragt')
        ..seedAdminAppointment(start: at(tomorrow, 10), end: at(tomorrow, 14), employeeId: 2);
      await openAdmin(tester, '/admin/termine/1', backend);
      await pick(tester, 'appt-employee', 'Sabine Krüger');
      await tapVisible(tester, find.byKey(const ValueKey('appt-confirm')));
      await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      await tester.pumpAndSettle();

      expect(
        find.text('Sabine Krüger ist zu dieser Zeit bereits eingeplant: ${formatTimeRange(at(tomorrow, 10), at(tomorrow, 14))} (Anfrage BR-2026-000001). '
            'Bitte eine andere Zeit oder einen anderen Mitarbeiter wählen.'),
        findsOneWidget,
      );
      expect(find.text('Zeitüberschneidung mit einem anderen Termin.'), findsOneWidget);
      expect(backend.adminAppointments.first['status'], 'angefragt');
      expect(find.text('Angefragt'), findsOneWidget);

      // Another employee is free: confirming works.
      await pick(tester, 'appt-employee', 'Ahmet Yilmaz');
      await tapVisible(tester, find.byKey(const ValueKey('appt-confirm')));
      await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      await tester.pumpAndSettle();
      expect(backend.adminAppointments.first['status'], 'bestaetigt');
      expect(find.byKey(const ValueKey('appt-banner')), findsNothing);
    });

    testWidgets('reschedule sends only the new times', (tester) async {
      final backend = FakeBackend()
        ..seedRequest(status: 'geplant')
        ..seedAdminAppointment(start: at(tomorrow, 8), end: at(tomorrow, 12), employeeId: 2);
      await openAdmin(tester, '/admin/termine/1', backend);
      expect(tester.widget<OutlinedButton>(find.byKey(const ValueKey('appt-save'))).onPressed, isNull, reason: 'nothing changed yet');
      expect(find.text('Wird die Zeit geändert, erhält der Kunde eine Benachrichtigung „Termin verschoben“.'), findsOneWidget);

      await pick(tester, 'appt-start', '09:00');
      await pick(tester, 'appt-end', '13:00');
      await tapVisible(tester, find.byKey(const ValueKey('appt-save')));

      expect(backend.appointmentUpdates.single.body, {'starts_at': formatApiDateTime(at(tomorrow, 9)), 'ends_at': formatApiDateTime(at(tomorrow, 13))});
      expect(find.text('Termin gespeichert.'), findsOneWidget);
      expect(find.text(formatTimeRange(at(tomorrow, 9), at(tomorrow, 13))), findsOneWidget);
    });

    testWidgets('end before start is caught before sending', (tester) async {
      final backend = FakeBackend()
        ..seedRequest(status: 'geplant')
        ..seedAdminAppointment(start: at(tomorrow, 8), end: at(tomorrow, 12), employeeId: 2);
      await openAdmin(tester, '/admin/termine/1', backend);
      await pick(tester, 'appt-end', '07:00');
      await tapVisible(tester, find.byKey(const ValueKey('appt-save')));
      expect(backend.appointmentUpdates, isEmpty);
      expect(find.text('Das Ende muss nach dem Beginn liegen.'), findsOneWidget);
    });

    testWidgets('complete only once the appointment has started', (tester) async {
      final yesterday = today().subtract(const Duration(days: 1));
      final backend = FakeBackend()
        ..seedRequest(status: 'in_arbeit')
        ..seedAdminAppointment(start: at(tomorrow, 8), end: at(tomorrow, 12), employeeId: 2)
        ..seedAdminAppointment(start: at(yesterday, 8), end: at(yesterday, 12), employeeId: 2);
      await openAdmin(tester, '/admin/termine/1', backend);
      expect(tester.widget<FilledButton>(find.byKey(const ValueKey('appt-complete'))).onPressed, isNull);
      expect(find.text('Als erledigt markieren ist erst ab Terminbeginn möglich.'), findsOneWidget);

      await openAdmin(tester, '/admin/termine/2', backend);
      await tapVisible(tester, find.byKey(const ValueKey('appt-complete')));
      expect(find.textContaining('wird als erledigt eingetragen. Der Kunde wird benachrichtigt.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      await tester.pumpAndSettle();

      expect(backend.appointmentUpdates.single.body, {'status': 'erledigt'});
      expect(find.text('Erledigt'), findsOneWidget);
      expect(find.text('Dieser Termin ist abgeschlossen. Nur die Hinweise können noch geändert werden.'), findsOneWidget);
      expect(find.byKey(const ValueKey('appt-start')), findsNothing, reason: 'closed appointments cannot be moved');
      expect(find.byKey(const ValueKey('appt-cancel')), findsNothing);

      await tester.enterText(find.byKey(const ValueKey('appt-notes')), 'Abnahme ohne Mängel.');
      await tapVisible(tester, find.byKey(const ValueKey('appt-save')));
      expect(backend.appointmentUpdates.last.body, {'notes': 'Abnahme ohne Mängel.'});
    });

    testWidgets('cancel asks first', (tester) async {
      final backend = FakeBackend()
        ..seedRequest(status: 'geplant')
        ..seedAdminAppointment(start: at(tomorrow, 8), end: at(tomorrow, 12), employeeId: 2);
      await openAdmin(tester, '/admin/termine/1', backend, size: tabletSize);
      await tapVisible(tester, find.byKey(const ValueKey('appt-cancel')));
      expect(find.text('Der Termin ${formatTimeRange(at(tomorrow, 8), at(tomorrow, 12))} wird abgesagt. Der Kunde wird benachrichtigt.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      await tester.pumpAndSettle();
      expect(backend.appointmentUpdates.single.body, {'status': 'abgesagt'});
      expect(find.text('Abgesagt'), findsOneWidget);
      noLayoutErrors(tester, 'appointment tablet');
    });

    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('new appointment from the request page ($label)', (tester) async {
        final backend = FakeBackend()..seedRequest(status: 'angenommen');
        await openAdmin(tester, '/admin/anfragen/1', backend, size: size);
        expect(find.text('Noch keine Termine.'), findsOneWidget);
        await tapVisible(tester, find.byKey(const ValueKey('new-appointment')));

        expect(tester.widget<TextField>(find.byKey(const ValueKey('appt-title'))).controller!.text, 'Termin BR-2026-000001');
        await pick(tester, 'appt-employee', 'Lukas Becker');
        noLayoutErrors(tester, 'new appointment $label');
        await tapVisible(tester, find.byKey(const ValueKey('appt-create')));

        final body = backend.appointmentCreates.single;
        expect(body['request_id'], 1);
        expect(body['employee_id'], 1);
        expect(body['status'], 'bestaetigt');
        expect((body['starts_at'] as String).endsWith('T08:00'), isTrue);
        expect((body['ends_at'] as String).endsWith('T12:00'), isTrue);
        expect(find.text('Termin angelegt.'), findsOneWidget);
        expect(find.byKey(const ValueKey('appt-when')), findsOneWidget);

        // Back on the request page the appointment is listed.
        await openAdmin(tester, '/admin/anfragen/1', backend, size: size);
        expect(find.byKey(const ValueKey('request-appointment-1')), findsOneWidget);
      });
    }

    testWidgets('new appointment: conflict keeps the form with the message', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'angenommen');
      // The form starts on the preferred date (Sun 10.01.2027 → Mon 11.01.2027), 08:00–12:00.
      final start = DateTime(2027, 1, 11);
      backend.seedAdminAppointment(start: at(start, 9), end: at(start, 10), employeeId: 1, requestId: 1);
      await openAdmin(tester, '/admin/termine/neu?anfrage=1', backend);
      await pick(tester, 'appt-employee', 'Lukas Becker');
      await tapVisible(tester, find.byKey(const ValueKey('appt-create')));
      expect(find.textContaining('Lukas Becker ist zu dieser Zeit bereits eingeplant'), findsOneWidget);
      expect(find.byKey(const ValueKey('appt-create')), findsOneWidget);
      expect(backend.adminAppointments, hasLength(1));
    });
  });

  group('Employees', () {
    for (final (label, size) in [('phone', phoneSize), ('tablet', tabletSize), ('desktop', desktopSize)]) {
      testWidgets('list with active / inactive / all filter ($label)', (tester) async {
        final backend = FakeBackend();
        await openAdmin(tester, '/admin/mitarbeiter', backend, size: size);
        expect(find.byKey(const ValueKey('employee-1')), findsOneWidget);
        expect(find.byKey(const ValueKey('employee-4')), findsNothing);
        expect(find.textContaining('Elektroniker · +49 171 0000001 · Keine anstehenden Termine'), findsOneWidget);
        noLayoutErrors(tester, 'employees $label');

        await tapVisible(tester, find.byKey(const ValueKey('employee-filter-inactive')));
        expect(find.byKey(const ValueKey('employee-4')), findsOneWidget);
        expect(find.byKey(const ValueKey('employee-1')), findsNothing);
        await tapVisible(tester, find.byKey(const ValueKey('employee-filter-all')));
        expect(find.byKey(const ValueKey('employee-1')), findsOneWidget);
        expect(find.byKey(const ValueKey('employee-4')), findsOneWidget);
      });
    }

    testWidgets('create: validation, colour, body', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/mitarbeiter', backend, size: phoneSize);
      await tapVisible(tester, find.byKey(const ValueKey('employee-new')));

      await tester.enterText(find.byKey(const ValueKey('employee-email')), 'kein-mail');
      await tester.enterText(find.byKey(const ValueKey('employee-hourly_rate')), '12,345');
      await tapVisible(tester, find.byKey(const ValueKey('employee-save')));
      expect(backend.employeeBodies, isEmpty);
      expect(find.text('Dieses Feld ist ein Pflichtfeld.'), findsNWidgets(2));
      expect(find.text('Bitte eine gültige E-Mail-Adresse eingeben.'), findsOneWidget);
      expect(find.text('Bitte einen Betrag wie 45,50 eingeben.'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('employee-first_name')), 'Mia');
      await tester.enterText(find.byKey(const ValueKey('employee-last_name')), 'Schulz');
      await tester.enterText(find.byKey(const ValueKey('employee-email')), 'mia@brovial.de');
      await tester.enterText(find.byKey(const ValueKey('employee-hourly_rate')), '45,5');
      await tapVisible(tester, find.byKey(const ValueKey('employee-color-#1565C0')));
      await tapVisible(tester, find.byKey(const ValueKey('employee-save')));

      expect(backend.employeeBodies.single, {
        'first_name': 'Mia',
        'last_name': 'Schulz',
        'position': null,
        'email': 'mia@brovial.de',
        'phone': null,
        'hourly_rate': 45.5,
        'calendar_color': '#1565C0',
      });
      expect(find.text('Mitarbeiter angelegt.'), findsOneWidget);
      expect(find.text('Mia Schulz'), findsWidgets);
      expect(tester.widget<TextField>(find.byKey(const ValueKey('employee-hourly_rate'))).controller!.text, '45,50');
      noLayoutErrors(tester, 'employee detail phone');
    });

    testWidgets('edit and duplicate email from the server', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/mitarbeiter/2', backend);
      await tester.enterText(find.byKey(const ValueKey('employee-position')), 'Fliesenlegermeisterin');
      await tapVisible(tester, find.byKey(const ValueKey('employee-save')));
      expect(backend.employeeBodies.single['position'], 'Fliesenlegermeisterin');
      expect(backend.employeeBodies.single['calendar_color'], '#2E7D32');
      expect(find.text('Mitarbeiter gespeichert.'), findsOneWidget);

      await openAdmin(tester, '/admin/mitarbeiter/neu', backend);
      await tester.enterText(find.byKey(const ValueKey('employee-first_name')), 'Zweite');
      await tester.enterText(find.byKey(const ValueKey('employee-last_name')), 'Sabine');
      await tester.enterText(find.byKey(const ValueKey('employee-email')), 'sabine@brovial.de');
      await tapVisible(tester, find.byKey(const ValueKey('employee-save')));
      expect(find.text('Diese E-Mail-Adresse gehört bereits zu einem anderen Mitarbeiter.'), findsOneWidget);
      expect(find.byKey(const ValueKey('employee-banner')), findsOneWidget);
    });

    testWidgets('deactivate is refused while appointments are ahead', (tester) async {
      final backend = FakeBackend()
        ..seedRequest(status: 'geplant')
        ..seedAdminAppointment(start: at(today().add(const Duration(days: 2)), 8), end: at(today().add(const Duration(days: 2)), 12), employeeId: 2);
      await openAdmin(tester, '/admin/mitarbeiter/2', backend);
      expect(find.byKey(const ValueKey('employee-appointment-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('employee-delete')), findsNothing, reason: 'has appointments');
      expect(find.textContaining('können nicht gelöscht werden, nur deaktiviert'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('employee-deactivate')));
      await tester.tap(find.widgetWithText(FilledButton, 'Deaktivieren'));
      await tester.pumpAndSettle();
      expect(find.text('Der Mitarbeiter hat noch einen anstehenden Termin. Bitte die Termine zuerst einem anderen Mitarbeiter zuweisen oder absagen.'), findsOneWidget);
      expect(backend.employees[1]['is_active'], isTrue);
    });

    testWidgets('deactivate and activate; the login note for employees with login', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/mitarbeiter/1', backend, size: tabletSize);
      await tapVisible(tester, find.byKey(const ValueKey('employee-deactivate')));
      expect(find.text('Der eigene Login wird ebenfalls gesperrt.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Deaktivieren'));
      await tester.pumpAndSettle();

      expect(find.text('Mitarbeiter deaktiviert.'), findsOneWidget);
      expect(find.text('Deaktiviert: kann keinen Terminen zugewiesen werden.'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('employee-activate')));
      expect(find.text('Aktiv: kann Terminen zugewiesen werden.'), findsOneWidget);
      expect(find.byKey(const ValueKey('employee-deactivate')), findsOneWidget);
      expect(backend.employees.first['is_active'], isTrue);
      noLayoutErrors(tester, 'employee tablet');
    });

    testWidgets('delete only without appointments and login', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/mitarbeiter/1', backend);
      expect(find.byKey(const ValueKey('employee-delete')), findsNothing, reason: 'Lukas has a login');

      await openAdmin(tester, '/admin/mitarbeiter/3', backend);
      await tapVisible(tester, find.byKey(const ValueKey('employee-delete')));
      expect(find.text('Ahmet Yilmaz wird endgültig gelöscht.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
      await tester.pumpAndSettle();

      expect(find.text('Mitarbeiter gelöscht.'), findsOneWidget);
      expect(backend.employees.map((e) => e['id']), isNot(contains(3)));
      expect(find.byKey(const ValueKey('employee-3')), findsNothing);
      expect(find.byKey(const ValueKey('employee-1')), findsOneWidget);
    });
  });
}
