import 'package:brovial/features/home/home_page.dart';
import 'package:brovial/models/offer.dart';
import 'package:brovial/services/customer_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void noLayoutErrors(WidgetTester tester, String where) =>
    expect(tester.takeException(), isNull, reason: 'layout error at: $where');

Future<TestApp> openAs(WidgetTester tester, String path, FakeBackend backend, {Size size = desktopSize}) =>
    pumpBrovialApp(tester, backend: backend, initialLocation: path, storedToken: 'token-customer', size: size);

void main() {
  group('Angebote', () {
    test('LineItem / Totals parse money strings into cents', () {
      final offer = Offer.fromJson(FakeBackend().seedOffer());
      expect(offer.items.map((i) => i.totalCents), [80325, 7497, 4500]);
      expect(offer.items.first.quantity, 42.5);
      expect(offer.totals!.gross, 104370);
      expect(offer.totals!.discountPercent, 500);
      expect(offer.canRespond, isTrue);
    });

    testWidgets('list shows number, status, amount and validity', (tester) async {
      final backend = FakeBackend()..seedOffer();
      await openAs(tester, '/angebote', backend, size: phoneSize);
      expect(find.text('AN-2026-000001'), findsOneWidget);
      expect(find.text('Offen'), findsOneWidget);
      expect(find.text('1.043,70 €'), findsOneWidget);
      expect(find.text('Gültig bis 31.12.2099'), findsOneWidget);
      noLayoutErrors(tester, 'offer list');
    });

    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('detail shows items and totals in German format ($label)', (tester) async {
        final backend = FakeBackend()..seedOffer();
        await openAs(tester, '/angebote/1', backend, size: size);

        expect(find.text('Spachtelarbeiten Q3, Wände'), findsOneWidget);
        if (size == phoneSize) {
          expect(find.text('42,5 m² × 18,90 €'), findsOneWidget);
        } else {
          expect(find.text('42,5 m²'), findsOneWidget);
          expect(find.text('18,90 €'), findsOneWidget);
        }
        expect(find.text('803,25 €'), findsOneWidget);
        expect(find.text('923,22 €'), findsOneWidget);
        expect(find.text('Rabatt 5 %'), findsOneWidget);
        expect(find.text('−46,16 €'), findsOneWidget);
        expect(find.text('877,06 €'), findsOneWidget);
        expect(find.text('Umsatzsteuer 19 %'), findsOneWidget);
        expect(find.text('166,64 €'), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('gross-total')), matching: find.text('1.043,70 €')), findsOneWidget);
        expect(find.text('Preise inkl. Abdeckarbeiten.'), findsOneWidget);
        noLayoutErrors(tester, 'offer detail $label');
      });
    }

    testWidgets('accept with confirmation', (tester) async {
      final backend = FakeBackend()..seedOffer();
      await openAs(tester, '/angebote/1', backend);
      await tapVisible(tester, find.text('Angebot annehmen'));
      expect(find.text('Angebot verbindlich annehmen?'), findsOneWidget);
      expect(find.textContaining('zum Gesamtbetrag von 1.043,70 €'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Angebot annehmen').last);
      await tester.pumpAndSettle();

      expect(backend.offers.first['status'], 'angenommen');
      expect(find.text('Angebot angenommen. Vielen Dank!'), findsOneWidget);
      expect(find.text('Angenommen'), findsOneWidget);
      expect(find.text('Angebot annehmen'), findsNothing, reason: 'answered offers have no buttons');
    });

    testWidgets('cancelling the confirmation changes nothing', (tester) async {
      final backend = FakeBackend()..seedOffer();
      await openAs(tester, '/angebote/1', backend);
      await tapVisible(tester, find.text('Angebot annehmen'));
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(backend.offers.first['status'], 'gesendet');
    });

    testWidgets('decline with a reason', (tester) async {
      final backend = FakeBackend()..seedOffer();
      await openAs(tester, '/angebote/1', backend);
      await tapVisible(tester, find.widgetWithText(OutlinedButton, 'Ablehnen'));
      expect(find.text('Ihr Grund erscheint im Chat zu dieser Anfrage, damit wir darauf eingehen können.'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('decline-reason')), 'Zu teuer, bitte ohne Anfahrt.');
      await tester.tap(find.widgetWithText(FilledButton, 'Ablehnen'));
      await tester.pumpAndSettle();

      expect(backend.declineBodies.single, {'reason': 'Zu teuer, bitte ohne Anfahrt.'});
      expect(find.text('Abgelehnt'), findsOneWidget);
      expect(find.text('Angebot abgelehnt.'), findsOneWidget);
    });

    testWidgets('expired offers show no actions', (tester) async {
      final backend = FakeBackend()..seedOffer(status: 'abgelaufen');
      await openAs(tester, '/angebote/1', backend);
      expect(find.text('Abgelaufen'), findsOneWidget);
      expect(find.text('Angebot annehmen'), findsNothing);
      expect(find.text('Ablehnen'), findsNothing);
    });

    testWidgets('unknown offer shows 404', (tester) async {
      await openAs(tester, '/angebote/9', FakeBackend());
      expect(find.text('Seite nicht gefunden'), findsOneWidget);
    });
  });

  group('Termine', () {
    testWidgets('upcoming, too-late and past appointments', (tester) async {
      final now = DateTime.now();
      final inThreeDays = DateTime(now.year, now.month, now.day + 3, 8);
      final soon = now.add(const Duration(hours: 5));
      final backend = FakeBackend()
        ..seedAppointment(start: inThreeDays, end: inThreeDays.add(const Duration(hours: 4)))
        ..seedAppointment(start: soon, end: soon.add(const Duration(hours: 1)))
        ..seedAppointment(start: now.subtract(const Duration(days: 7)), end: now.subtract(const Duration(days: 7, hours: -2)), status: 'erledigt');
      await openAs(tester, '/termine', backend, size: phoneSize);

      expect(find.text('Anstehende Termine'), findsOneWidget);
      expect(find.text('Vergangene und abgesagte Termine'), findsOneWidget);
      expect(find.text('Ihr Ansprechpartner: Lukas B.'), findsNWidgets(2));
      expect(find.text('Erledigt'), findsOneWidget);
      expect(find.text('Termin absagen'), findsOneWidget, reason: 'only the one ≥ 24 h ahead');
      expect(find.text('Absagen sind bis 24 Stunden vorher möglich. Bitte schreiben Sie uns kurzfristig im Chat.'), findsOneWidget);
      noLayoutErrors(tester, 'appointments list');

      await tapVisible(tester, find.text('Termin absagen'));
      expect(find.text('Termin absagen?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Termin absagen'));
      await tester.pumpAndSettle();
      expect(backend.appointments.first['status'], 'abgesagt');
      expect(find.text('Termin abgesagt.'), findsOneWidget);
    });

    testWidgets('book from the request page: validation, window, send', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'angenommen');
      await openAs(tester, '/anfragen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('request-book')));
      expect(find.text('Für Anfrage BR-2026-000001'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('book-submit')));
      expect(find.text('Dieses Feld ist ein Pflichtfeld.'), findsOneWidget);
      expect(find.text('Bitte ein Zeitfenster wählen.'), findsOneWidget);
      expect(backend.appointmentBodies, isEmpty);

      await tapVisible(tester, find.byKey(const ValueKey('book-day')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Vormittag (08–12 Uhr)'));
      await tester.enterText(find.widgetWithText(TextField, 'Hinweise (optional)'), 'Bitte bei Müller klingeln.');
      await tapVisible(tester, find.byKey(const ValueKey('book-submit')));

      final body = backend.appointmentBodies.single;
      final start = DateTime.parse(body['starts_at'] as String);
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      expect(body['request_id'], 1);
      expect(body.containsKey('inspection'), isFalse);
      expect(body['starts_at'], endsWith('T08:00'));
      expect(body['ends_at'], endsWith('T12:00'));
      expect(start.isBefore(DateTime(tomorrow.year, tomorrow.month, tomorrow.day)), isFalse, reason: 'from tomorrow on');
      expect(start.weekday, isNot(DateTime.sunday));
      expect(body['notes'], 'Bitte bei Müller klingeln.');
      expect(find.text('Terminwunsch gesendet. Wir bestätigen ihn so schnell wie möglich.'), findsOneWidget);
      expect(find.text('Angefragt'), findsOneWidget, reason: 'back on the appointment list');
    });

    testWidgets('server field errors appear on the booking form', (tester) async {
      final backend = FakeBackend()
        ..seedRequest(status: 'geplant')
        ..appointmentFieldErrors = {'starts_at': 'Termine sind frühestens ab morgen möglich.'};
      await openAs(tester, '/termine/neu?anfrage=1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('book-day')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Nachmittag (15–19 Uhr)'));
      await tapVisible(tester, find.byKey(const ValueKey('book-submit')));
      expect(find.text('Termine sind frühestens ab morgen möglich.'), findsOneWidget);
      expect(find.text('Bitte überprüfen Sie Ihre Eingaben.'), findsOneWidget);
    });

    testWidgets('no booking before an offer is accepted', (tester) async {
      final backend = FakeBackend()..seedRequest();
      await openAs(tester, '/anfragen/1', backend);
      expect(find.byKey(const ValueKey('request-book')), findsNothing);
      await openAs(tester, '/termine/neu?anfrage=1', backend);
      expect(find.text('Ein Termin kann erst nach Annahme eines Angebots angefragt werden.'), findsOneWidget);
    });

    testWidgets('requests a free inspection before accepting an offer', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'neu');
      await openAs(tester, '/anfragen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('request-inspection')));
      expect(find.text('Kostenlose Besichtigung vor Ort'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('book-day')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Vormittag (08–12 Uhr)'));
      await tapVisible(tester, find.byKey(const ValueKey('book-submit')));

      expect(backend.appointmentBodies.single['inspection'], isTrue);
      expect(backend.appointmentBodies.single['request_id'], 1);
      expect(find.text('Angefragt'), findsOneWidget);
    });

    testWidgets('books a standalone inspection with the visit address', (tester) async {
      final backend = FakeBackend();
      await openAs(tester, '/', backend);
      await tapVisible(tester, find.text('Besichtigung buchen'));
      expect(find.text('Kostenlose Besichtigung vor Ort'), findsOneWidget);
      for (final (id, value) in [('street', 'Musterweg 10'), ('zip', '38118'), ('city', 'Braunschweig')]) {
        final field = find.byKey(ValueKey('inspection-$id'));
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }
      await tapVisible(tester, find.byKey(const ValueKey('book-day')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Vormittag (08–12 Uhr)'));
      await tapVisible(tester, find.byKey(const ValueKey('book-submit')));

      final body = backend.appointmentBodies.single;
      expect(body.containsKey('request_id'), isFalse);
      expect(body['inspection'], isTrue);
      expect(body['street'], 'Musterweg 10');
      expect(body['zip'], '38118');
      expect(body['city'], 'Braunschweig');
      expect(find.text('Kostenlose Besichtigung vor Ort'), findsOneWidget);
    });

    testWidgets('guest requests an inspection without an account or service request', (tester) async {
      final backend = FakeBackend();
      await pumpBrovialApp(tester, backend: backend);
      await tapVisible(tester, find.text('Besichtigung buchen'));
      await tapVisible(tester, find.byKey(const ValueKey('guest-inspection-service')));
      await tapVisible(tester, find.text('Elektroinstallation').last);
      for (final (id, value) in [
        ('name', 'Max Muster'), ('phone', '0531 123456'), ('email', 'max@example.com'),
        ('street', 'Musterweg 10'), ('zip', '38118'), ('city', 'Braunschweig'),
      ]) {
        final field = find.byKey(ValueKey('guest-inspection-$id'));
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }
      await tapVisible(tester, find.byKey(const ValueKey('book-day')));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('guest-inspection-submit')));

      expect(backend.appointmentBodies.single['service_id'], 1);
      expect(backend.appointmentBodies.single['email'], 'max@example.com');
      expect(backend.appointmentBodies.single.containsKey('request_id'), isFalse);
      expect(backend.submittedRequests, isEmpty);
      expect(find.text('Terminwunsch gesendet. Wir bestätigen ihn so schnell wie möglich.'), findsOneWidget);
    });

    test('local times are sent without time zone', () {
      expect(formatLocalDateTime(DateTime(2026, 12, 3, 8, 5)), '2026-12-03T08:05');
    });
  });

  group('Chat', () {
    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('send, receive by polling ($label)', (tester) async {
        final backend = FakeBackend()
          ..seedRequest()
          ..seedMessage(1, 'Guten Tag! Wann passt Ihnen ein Besichtigungstermin?');
        await openAs(tester, '/anfragen/1/chat', backend, size: size);

        expect(find.text('Chat zu BR-2026-000001'), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('message-1')), matching: find.text('BROVIAL')), findsOneWidget);
        expect(find.text('Guten Tag! Wann passt Ihnen ein Besichtigungstermin?'), findsOneWidget);

        await tester.enterText(find.byKey(const ValueKey('chat-input')), 'Am Donnerstag ab 9 Uhr.');
        await tester.tap(find.byKey(const ValueKey('chat-send')));
        await tester.pumpAndSettle();
        expect(find.text('Am Donnerstag ab 9 Uhr.'), findsOneWidget);
        expect(backend.messages[1]!.last['body'], 'Am Donnerstag ab 9 Uhr.');
        expect(tester.widget<TextField>(find.byKey(const ValueKey('chat-input'))).controller!.text, isEmpty);

        backend.seedMessage(1, 'Passt, wir kommen um 9 Uhr.');
        await tester.pump(const Duration(seconds: 10)); // poll interval
        await tester.pumpAndSettle();
        expect(find.text('Passt, wir kommen um 9 Uhr.'), findsOneWidget);
        final polls = backend.requests.where((r) => r.url.path.endsWith('/requests/1/messages') && r.method == 'GET');
        expect(polls.last.url.queryParameters['after_id'], '2', reason: 'only newer messages are fetched');
        noLayoutErrors(tester, 'chat $label');
      });
    }

    testWidgets('rate limit message and empty input', (tester) async {
      final backend = FakeBackend()
        ..seedRequest()
        ..messagesRateLimited = true;
      await openAs(tester, '/anfragen/1/chat', backend);
      expect(find.text('Noch keine Nachrichten. Schreiben Sie uns, wir antworten so schnell wie möglich.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('chat-send')));
      await tester.pumpAndSettle();
      expect(backend.requests.where((r) => r.method == 'POST'), isEmpty, reason: 'empty messages are not sent');

      await tester.enterText(find.byKey(const ValueKey('chat-input')), 'Hallo');
      await tester.tap(find.byKey(const ValueKey('chat-send')));
      await tester.pumpAndSettle();
      expect(find.text('Sie haben zu viele Nachrichten in kurzer Zeit gesendet. Bitte warten Sie einen Moment.'), findsOneWidget);
    });

    testWidgets('overview lists requests with unread counts', (tester) async {
      final backend = FakeBackend()..seedRequest();
      backend.storedRequests.first['unread_messages'] = 2;
      await openAs(tester, '/nachrichten', backend);
      final row = find.byKey(const ValueKey('conversation-1'));
      expect(find.descendant(of: row, matching: find.text('2')), findsOneWidget);
      await tapVisible(tester, row);
      expect(find.text('Chat zu BR-2026-000001'), findsOneWidget);
    });

    testWidgets('request page opens its chat', (tester) async {
      final backend = FakeBackend()..seedRequest();
      await openAs(tester, '/anfragen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('request-chat')));
      expect(find.text('Chat zu BR-2026-000001'), findsOneWidget);
    });
  });

  group('Benachrichtigungen', () {
    testWidgets('bell shows unread count; tapping a notification opens its page', (tester) async {
      final backend = FakeBackend()
        ..seedOffer()
        ..seedNotification(type: 'message', title: 'Neue Nachricht von BROVIAL', link: '/anfragen/1/chat', read: true)
        ..seedNotification(type: 'offer_sent', title: 'Neues Angebot AN-2026-000001', link: '/angebote/1');
      await openAs(tester, '/', backend);

      final bell = find.byKey(const ValueKey('notification-bell'));
      expect(find.descendant(of: bell, matching: find.text('1')), findsOneWidget);
      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(find.text('1 ungelesene Benachrichtigung'), findsOneWidget);

      await tester.tap(find.text('Neues Angebot AN-2026-000001'));
      await tester.pumpAndSettle();
      expect(find.text('Preise inkl. Abdeckarbeiten.'), findsOneWidget, reason: 'offer detail opened');
      expect(backend.notifications.first['is_read'], isTrue);
      expect(find.descendant(of: bell, matching: find.text('1')), findsNothing);
    });

    testWidgets('mark all as read', (tester) async {
      final backend = FakeBackend()
        ..seedNotification(type: 'invoice_created', title: 'Neue Rechnung RE-2026-00001', link: '/rechnungen/1')
        ..seedNotification(type: 'appointment_confirmed', title: 'Termin bestätigt', link: '/termine');
      await openAs(tester, '/benachrichtigungen', backend, size: phoneSize);
      expect(find.text('2 ungelesene Benachrichtigungen'), findsOneWidget);
      await tester.tap(find.text('Alle als gelesen markieren'));
      await tester.pumpAndSettle();
      expect(find.text('Keine ungelesenen Benachrichtigungen'), findsOneWidget);
      expect(backend.notifications.every((n) => n['is_read'] == true), isTrue);
      noLayoutErrors(tester, 'notifications phone');
    });

    testWidgets('admins see the bell but not customer pages', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/benachrichtigungen', storedToken: 'token-admin');
      expect(find.byKey(const ValueKey('notification-bell')), findsOneWidget);
      expect(find.text('Keine Benachrichtigungen.'), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
    });
  });

  group('Rechnungen', () {
    testWidgets('list with status and amount', (tester) async {
      final backend = FakeBackend()
        ..seedInvoice()
        ..seedInvoice(status: 'ueberfaellig')
        ..seedInvoice(status: 'bezahlt');
      await openAs(tester, '/rechnungen', backend, size: phoneSize);
      expect(find.text('RE-2026-00001'), findsOneWidget);
      expect(find.text('Offen'), findsOneWidget);
      expect(find.text('Überfällig'), findsOneWidget);
      expect(find.text('Bezahlt'), findsOneWidget);
      expect(find.text('1.043,70 €'), findsNWidgets(3));
      expect(find.text('Fällig am 11.12.2026'), findsNWidgets(2), reason: 'paid invoices show no due date');
      noLayoutErrors(tester, 'invoice list');
    });

    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('detail and PDF download link ($label)', (tester) async {
        final backend = FakeBackend()..seedInvoice();
        final app = await openAs(tester, '/rechnungen/1', backend, size: size);

        expect(find.text('Leistungsdatum: 25.11.2026'), findsOneWidget);
        expect(find.text('Rechnungsdatum: 27.11.2026'), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('gross-total')), matching: find.text('1.043,70 €')), findsOneWidget);
        expect(find.text('Vielen Dank für Ihren Auftrag.'), findsOneWidget);

        await tapVisible(tester, find.byKey(const ValueKey('invoice-pdf')));
        expect(app.links.opened.single.toString(), 'http://api.test/api/invoices/1/pdf?token=download-token');
        noLayoutErrors(tester, 'invoice detail $label');
      });
    }

    testWidgets('paid invoice shows the payment date', (tester) async {
      final backend = FakeBackend()..seedInvoice(status: 'bezahlt');
      await openAs(tester, '/rechnungen/1', backend);
      expect(find.text('Bezahlt am 01.12.2026'), findsOneWidget);
      expect(find.textContaining('Fällig am'), findsNothing);
    });
  });
}
