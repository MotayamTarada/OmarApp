import 'package:brovial/core/formatting.dart';
import 'package:brovial/core/money.dart';
import 'package:brovial/features/home/home_page.dart';
import 'package:brovial/models/form_answer.dart' show formatApiDate;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

void noLayoutErrors(WidgetTester tester, String where) =>
    expect(tester.takeException(), isNull, reason: 'layout error at: $where');

Future<TestApp> openAdmin(WidgetTester tester, String path, FakeBackend backend, {Size size = desktopSize}) =>
    pumpBrovialApp(tester, backend: backend, initialLocation: path, storedToken: 'token-admin', size: size);

Text textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(ValueKey(key)));

void main() {
  group('OfferMath (same rounding as Money.php)', () {
    test('parses German and English decimals, rejects everything else', () {
      expect(OfferMath.parseHundredths('18,9'), 1890);
      expect(OfferMath.parseHundredths('18.90'), 1890);
      expect(OfferMath.parseHundredths(' 42 '), 4200);
      expect(OfferMath.parseHundredths('0,05'), 5);
      for (final bad in ['', '-1', '1,234', '1.000,00', 'abc', '1e3', '12,']) {
        expect(OfferMath.parseHundredths(bad), isNull, reason: bad);
      }
    });

    test('formats input values', () {
      expect(OfferMath.formatInput(4250), '42,5');
      expect(OfferMath.formatInput(100), '1');
      expect(OfferMath.formatInput(1890, keepCents: true), '18,90');
      expect(OfferMath.formatInput(5, keepCents: true), '0,05');
    });

    test('totals match the server example (803,25 + 74,97 + 45,00, 5 % discount)', () {
      final lines = [OfferMath.lineTotal(4250, 1890), OfferMath.lineTotal(300, 2499), OfferMath.lineTotal(100, 4500)];
      expect(lines, [80325, 7497, 4500]);
      final t = OfferMath.totals(lines, 500);
      expect(t.subtotal, 92322);
      expect(t.discountAmount, 4616);
      expect(t.net, 87706);
      expect(t.vat, 16664);
      expect(t.gross, 104370);
    });

    test('rounds half up and stays exact for large amounts', () {
      expect(OfferMath.lineTotal(150, 333), 500); // 4,995 → 5,00
      expect(OfferMath.percentOf(1, 5000), 1); // 0,5 ct → 1 ct
      // 999 999,99 × 99 999,99: beyond 2^53 before the division.
      expect(OfferMath.lineTotal(99999999, 9999999), 9999998900000);
    });
  });

  group('Admin access', () {
    testWidgets('customers are sent away from /admin', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/admin', storedToken: 'token-customer');
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Anfragen nach Status'), findsNothing);
    });

    testWidgets('logged-out users must log in first', (tester) async {
      final app = await pumpBrovialApp(tester, initialLocation: '/admin/anfragen');
      expect(find.text('Anmelden'), findsWidgets);
      expect(app.backend.requests.where((r) => r.url.path.contains('/admin/')), isEmpty);
    });
  });

  group('Dashboard', () {
    for (final (label, size) in [('phone', phoneSize), ('tablet', tabletSize), ('desktop', desktopSize)]) {
      testWidgets('shows the key figures ($label)', (tester) async {
        final backend = FakeBackend()..seedRequest();
        await openAdmin(tester, '/admin', backend, size: size);

        Finder inKpi(String kpi, String text) => find.descendant(of: find.byKey(ValueKey(kpi)), matching: find.text(text));
        expect(inKpi('kpi-new', '3'), findsOneWidget);
        expect(inKpi('kpi-progress', '4'), findsOneWidget);
        expect(inKpi('kpi-offers', '1 Entwurf'), findsOneWidget);
        expect(inKpi('kpi-revenue', '1.250,00 €'), findsOneWidget);
        expect(inKpi('kpi-revenue', 'Dieses Jahr: 18.400,50 €'), findsOneWidget);
        expect(inKpi('kpi-open-invoices', 'Summe 980,00 €'), findsOneWidget);
        expect(inKpi('kpi-overdue', '1'), findsOneWidget);
        expect(inKpi('kpi-overdue', 'Summe 357,00 €'), findsOneWidget);
        expect(inKpi('kpi-appointments', '1 Terminwunsch offen'), findsOneWidget);
        expect(inKpi('kpi-messages', '4'), findsOneWidget);

        await tester.ensureVisible(find.byKey(const ValueKey('status-count-abgeschlossen')));
        expect(textOf(tester, 'status-count-abgeschlossen').data, '7');
        expect(find.text('Max Mustermann · Ali Kaya · Spachtelarbeiten'), findsOneWidget);
        expect(find.textContaining('BR-2026-000001 · Max Mustermann'), findsOneWidget);
        noLayoutErrors(tester, 'dashboard $label');
      });
    }

    testWidgets('a KPI opens the filtered request list', (tester) async {
      final backend = FakeBackend()
        ..seedRequest()
        ..seedRequest(status: 'in_arbeit');
      await openAdmin(tester, '/admin', backend);
      await tapVisible(tester, find.byKey(const ValueKey('kpi-new')));

      final chip = tester.widget<ChoiceChip>(find.byKey(const ValueKey('filter-neu')));
      expect(chip.selected, isTrue);
      expect(find.byKey(const ValueKey('admin-request-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-request-2')), findsNothing);
      expect(backend.requests.last.url.queryParameters['status'], 'neu');
    });
  });

  group('Requests and status workflow', () {
    testWidgets('a request sent without an account is marked „Ohne Konto“', (tester) async {
      final backend = FakeBackend()
        ..seedRequest()
        ..guestCustomer = true;
      await openAdmin(tester, '/admin/anfragen', backend);
      expect(find.textContaining('Max Mustermann (Ohne Konto)'), findsOneWidget);
      await openAdmin(tester, '/admin/anfragen/1', backend);
      expect(find.byKey(const ValueKey('customer-guest-badge')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('filter chips switch the list', (tester) async {
      final backend = FakeBackend()
        ..seedRequest()
        ..seedRequest(status: 'in_arbeit');
      await openAdmin(tester, '/admin/anfragen', backend, size: phoneSize);
      expect(find.byKey(const ValueKey('admin-request-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-request-2')), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('filter-in_arbeit')));
      expect(find.byKey(const ValueKey('admin-request-1')), findsNothing);
      expect(find.byKey(const ValueKey('admin-request-2')), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('filter-storniert')));
      expect(find.text('Keine Anfragen in diesem Status.'), findsOneWidget);
      noLayoutErrors(tester, 'requests phone');
    });

    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('detail shows customer, answers and the allowed status changes ($label)', (tester) async {
        final backend = FakeBackend()..seedRequest(status: 'angenommen');
        await openAdmin(tester, '/admin/anfragen/1', backend, size: size);

        expect(find.text('Max Mustermann'), findsWidgets);
        expect(find.text('kunde@brovial.de'), findsOneWidget);
        expect(find.text('Fläche'), findsOneWidget);
        expect(find.byKey(const ValueKey('set-status-geplant')), findsOneWidget);
        expect(find.byKey(const ValueKey('set-status-in_arbeit')), findsOneWidget);
        expect(find.byKey(const ValueKey('set-status-storniert')), findsOneWidget);
        expect(find.byKey(const ValueKey('set-status-abgeschlossen')), findsNothing, reason: 'angenommen → abgeschlossen is not allowed');
        noLayoutErrors(tester, 'admin request $label');
      });
    }

    testWidgets('status change asks first and reloads', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'in_arbeit');
      await openAdmin(tester, '/admin/anfragen/1', backend);

      await tapVisible(tester, find.byKey(const ValueKey('set-status-abgeschlossen')));
      expect(find.text('Die Anfrage BR-2026-000001 wird auf „Abgeschlossen“ gesetzt. Der Kunde wird benachrichtigt.'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(backend.statusChanges, isEmpty);

      await tapVisible(tester, find.byKey(const ValueKey('set-status-abgeschlossen')));
      await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      await tester.pumpAndSettle();

      expect(backend.statusChanges.single, (requestId: 1, status: 'abgeschlossen'));
      expect(find.text('Status geändert.'), findsOneWidget);
      expect(find.text('Diese Anfrage ist abgeschlossen oder storniert.'), findsOneWidget);
      expect(find.byKey(const ValueKey('new-offer')), findsNothing);
    });

    testWidgets('cancelling warns about offers and appointments', (tester) async {
      final backend = FakeBackend()..seedRequest();
      await openAdmin(tester, '/admin/anfragen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('set-status-storniert')));
      expect(find.text('Offene Angebote verfallen und offene Termine werden abgesagt.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      await tester.pumpAndSettle();
      expect(backend.storedRequests.single['status'], 'storniert');
    });
  });

  group('Customers', () {
    testWidgets('list, search and detail', (tester) async {
      final backend = FakeBackend()..seedRequest();
      await openAdmin(tester, '/admin/kunden', backend, size: phoneSize);
      expect(find.text('2 Kunden'), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-customer-2')), findsOneWidget);
      expect(find.text('Deaktiviert'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('customer-search')), 'potsdam');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(backend.requests.last.url.queryParameters['search'], 'potsdam');
      expect(find.byKey(const ValueKey('admin-customer-2')), findsNothing);
      expect(find.byKey(const ValueKey('admin-customer-3')), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('customer-search')), '');
      await tester.tap(find.text('Suchen'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('admin-customer-2')));

      expect(find.text('Bezahlt: 1.190,00 €'), findsOneWidget);
      expect(find.text('Offen: 357,00 €'), findsOneWidget);
      expect(find.text('Kunde seit 01.10.2026'), findsOneWidget);
      expect(find.text('Spachtelarbeiten Q1–Q4'), findsOneWidget);
      noLayoutErrors(tester, 'customer detail phone');
    });
  });

  group('Offer builder', () {
    Future<void> fillExampleOffer(WidgetTester tester) async {
      // Line 1 is prefilled from the request: service name, 42,5 m².
      expect(tester.widget<TextField>(find.byKey(const ValueKey('item-0-description'))).controller!.text, seededServiceNames[4]);
      expect(tester.widget<TextField>(find.byKey(const ValueKey('item-0-quantity'))).controller!.text, '42,5');
      expect(find.descendant(of: find.byKey(const ValueKey('item-0-unit')), matching: find.text('m²')), findsOneWidget);

      await enter(tester, 'item-0-price', '18,9');
      expect(textOf(tester, 'line-total-0').data, 'Summe: 803,25 €');

      await tapVisible(tester, find.byKey(const ValueKey('add-item')));
      await enter(tester, 'item-1-description', 'Spachtelmasse');
      await enter(tester, 'item-1-quantity', '3');
      await enter(tester, 'item-1-price', '24,99');

      await tapVisible(tester, find.byKey(const ValueKey('add-item')));
      await enter(tester, 'item-2-description', 'Anfahrt');
      await enter(tester, 'item-2-price', '45');
      await tapVisible(tester, find.byKey(const ValueKey('item-2-unit')));
      await tester.tap(find.text('pauschal').last);
      await tester.pumpAndSettle();

      await enter(tester, 'discount', '5');
    }

    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('live totals and saving a draft ($label)', (tester) async {
        final backend = FakeBackend()..seedRequest();
        await openAdmin(tester, '/admin/anfragen/1/angebot', backend, size: size);
        expect(find.text('Neues Angebot'), findsWidgets);
        await fillExampleOffer(tester);

        expect(find.text('923,22 €'), findsOneWidget);
        expect(find.text('−46,16 €'), findsOneWidget);
        expect(find.text('166,64 €'), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('gross-total')), matching: find.text('1.043,70 €')), findsOneWidget);
        noLayoutErrors(tester, 'builder $label');

        await tapVisible(tester, find.byKey(const ValueKey('save-draft')));

        final body = backend.offerBodies.single;
        expect(body['discount_percent'], 5);
        expect(body['valid_until'], formatApiDate(today().add(const Duration(days: 30))));
        expect(body.containsKey('notes'), isFalse);
        final items = (body['items'] as List).cast<Map<String, dynamic>>();
        expect(items[0], {
          'description': seededServiceNames[4],
          'quantity': 42.5,
          'unit': 'm2',
          'unit_price': 18.9,
          'item_type': 'leistung',
          'service_id': 5,
        });
        expect(items[1], {'description': 'Spachtelmasse', 'quantity': 3, 'unit': 'stueck', 'unit_price': 24.99, 'item_type': 'leistung'});
        expect(items[2]['unit'], 'pauschal');
        expect(items[2]['unit_price'], 45);

        // Now on the saved draft: still editable, server totals match the preview.
        expect(find.text('Entwurf gespeichert.'), findsOneWidget);
        expect(find.text('Angebot AN-2026-000001'), findsWidgets);
        expect(find.text('Entwurf'), findsOneWidget);
        expect(backend.offers.single['gross_total'], '1043.70');
        expect(tester.widget<TextField>(find.byKey(const ValueKey('item-0-price'))).controller!.text, '18,90');
        expect(find.descendant(of: find.byKey(const ValueKey('gross-total')), matching: find.text('1.043,70 €')), findsOneWidget);
      });
    }

    testWidgets('save & send asks with amount and customer, then sends', (tester) async {
      final backend = FakeBackend()..seedRequest();
      await openAdmin(tester, '/admin/anfragen/1/angebot', backend);
      await fillExampleOffer(tester);

      await tapVisible(tester, find.byKey(const ValueKey('save-send')));
      expect(find.text('Das Angebot über 1.043,70 € wird an Max Mustermann gesendet. Danach kann es nicht mehr bearbeitet werden.'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(backend.offerBodies, isEmpty, reason: 'cancel saves nothing');

      await tapVisible(tester, find.byKey(const ValueKey('save-send')));
      await tester.tap(find.widgetWithText(FilledButton, 'Speichern & senden').last);
      await tester.pumpAndSettle();

      expect(backend.sentOffers, [1]);
      expect(find.text('Angebot gesendet.'), findsOneWidget);
      // Back on the request: the offer is listed as sent, the status moved on.
      expect(find.byKey(const ValueKey('admin-offer-1')), findsOneWidget);
      expect(find.text('Offen'), findsOneWidget);
      expect(find.text('Angebot erstellt'), findsWidgets);

      // A sent offer opens read-only.
      await tapVisible(tester, find.byKey(const ValueKey('admin-offer-1')));
      expect(find.text('Dieses Angebot wurde bereits gesendet und kann nicht mehr bearbeitet werden.'), findsOneWidget);
      expect(find.byKey(const ValueKey('save-draft')), findsNothing);
      expect(find.text('Anfahrt'), findsOneWidget);
    });

    testWidgets('editing a draft sends PUT and can remove lines', (tester) async {
      final backend = FakeBackend()..seedRequest();
      backend.seedOffer(status: 'entwurf');
      await openAdmin(tester, '/admin/angebote/1', backend);
      expect(find.byKey(const ValueKey('item-2')), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(const ValueKey('discount'))).controller!.text, '5');

      await tapVisible(tester, find.byTooltip('Position 3 entfernen'));
      expect(find.byKey(const ValueKey('item-2')), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('save-draft')));

      expect(backend.requests.where((r) => r.method == 'PUT' && r.url.path.endsWith('/admin/offers/1')), hasLength(1));
      expect((backend.offerBodies.single['items'] as List), hasLength(2));
      expect(backend.offers.single['subtotal'], '878.22');
    });

    testWidgets('client validation blocks bad input before sending', (tester) async {
      final backend = FakeBackend()..seedRequest();
      await openAdmin(tester, '/admin/anfragen/1/angebot', backend, size: phoneSize);
      await enter(tester, 'item-0-description', '');
      await enter(tester, 'item-0-quantity', '0');
      await enter(tester, 'item-0-price', '12,345');
      await enter(tester, 'discount', '150');
      await tapVisible(tester, find.byKey(const ValueKey('save-draft')));

      expect(backend.offerBodies, isEmpty);
      expect(find.text('Bitte prüfen Sie die markierten Angaben.'), findsOneWidget);
      expect(find.text('Dieses Feld ist ein Pflichtfeld.'), findsOneWidget);
      expect(find.text('Bitte eine Menge größer 0 eingeben.'), findsOneWidget);
      expect(find.text('Bitte eine Zahl mit höchstens 2 Nachkommastellen eingeben.'), findsOneWidget);
      expect(find.text('Der Rabatt muss zwischen 0 und 100 % liegen.'), findsOneWidget);
      noLayoutErrors(tester, 'builder errors phone');
    });

    testWidgets('server field errors appear at the right line', (tester) async {
      final backend = FakeBackend()
        ..seedRequest()
        ..offerFieldErrors = {'items.0.description': 'Die Beschreibung ist zu lang.', 'valid_until': 'Das Datum liegt in der Vergangenheit.'};
      await openAdmin(tester, '/admin/anfragen/1/angebot', backend);
      await enter(tester, 'item-0-price', '10');
      await tapVisible(tester, find.byKey(const ValueKey('save-draft')));

      expect(backend.offerBodies, hasLength(1));
      expect(find.text('Die Beschreibung ist zu lang.'), findsOneWidget);
      expect(find.text('Das Datum liegt in der Vergangenheit.'), findsOneWidget);
      expect(find.byKey(const ValueKey('builder-banner')), findsOneWidget);
      expect(find.text('Neues Angebot'), findsWidgets, reason: 'stays on the builder');
    });

    testWidgets('finished requests offer no new offer button', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'abgeschlossen');
      await openAdmin(tester, '/admin/anfragen/1', backend);
      expect(find.byKey(const ValueKey('new-offer')), findsNothing);
    });
  });
}
