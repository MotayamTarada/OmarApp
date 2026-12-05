import 'package:brovial/core/formatting.dart';
import 'package:brovial/models/form_answer.dart' show formatApiDate;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  // A confirmation snackbar from the previous step must not cover the target.
  ScaffoldMessenger.maybeOf(tester.element(finder))?.clearSnackBars();
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  final f = find.byKey(ValueKey(key));
  await tester.ensureVisible(f);
  await tester.enterText(f, text);
  await tester.pumpAndSettle();
}

void noLayoutErrors(WidgetTester tester, String where) =>
    expect(tester.takeException(), isNull, reason: 'layout error at: $where');

Future<TestApp> openAs(WidgetTester tester, String path, FakeBackend backend, {String token = 'token-admin', Size size = desktopSize}) =>
    pumpBrovialApp(tester, backend: backend, initialLocation: path, storedToken: token, size: size);

/// Invoice 1 (cancelled, paid before) and its Stornorechnung 2.
FakeBackend withStorno() {
  final backend = FakeBackend()..seedRequest(status: 'abgeschlossen');
  final original = backend.seedInvoice(status: 'storniert')..['paid_at'] = '2026-12-01 09:00:00';
  final storno = backend.seedInvoice(status: 'storno')
    ..['cancels_invoice_id'] = original['id']
    ..['cancels_number'] = original['invoice_number']
    ..['cancel_reason'] = 'Doppelt berechnet.'
    ..['offer_id'] = null;
  for (final k in ['subtotal', 'discount_amount', 'net_total', 'vat_amount', 'gross_total']) {
    storno[k] = '-${original[k]}';
  }
  storno['items'] = [
    for (final item in (original['items']! as List).cast<Map<String, Object?>>()) {...item, 'quantity': -(item['quantity']! as num), 'total': '-${item['total']}'},
  ];
  original
    ..['cancelled_by_id'] = storno['id']
    ..['cancelled_by_number'] = storno['invoice_number'];
  return backend;
}

void main() {
  group('Customer: Stornorechnung', () {
    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('list and storno detail with negative amounts ($label)', (tester) async {
        final backend = withStorno();
        await openAs(tester, '/rechnungen', backend, token: 'token-customer', size: size);
        expect(find.text('Stornorechnung'), findsOneWidget);
        expect(find.text('Storno zu Rechnung RE-2026-00001'), findsOneWidget);
        expect(find.text('Storniert durch Stornorechnung RE-2026-00002'), findsOneWidget);
        expect(find.text('-1.043,70 €'), findsOneWidget);
        noLayoutErrors(tester, 'invoices $label');

        await openAs(tester, '/rechnungen/2', backend, token: 'token-customer', size: size);
        expect(find.textContaining('hebt die Rechnung RE-2026-00001 vollständig auf'), findsOneWidget);
        expect(find.text('Grund: Doppelt berechnet.'), findsOneWidget);
        expect(find.text('-803,25 €'), findsOneWidget);
        expect(find.text('+46,16 €'), findsOneWidget, reason: 'the discount is added back');
        expect(find.descendant(of: find.byKey(const ValueKey('gross-total')), matching: find.text('-1.043,70 €')), findsOneWidget);
        expect(find.textContaining('Bankverbindung'), findsNothing, reason: 'nothing to pay');
        noLayoutErrors(tester, 'storno $label');

        await tapVisible(tester, find.byKey(const ValueKey('invoice-cancels')));
        expect(find.text('Diese Rechnung wurde storniert und muss nicht mehr bezahlt werden.'), findsOneWidget);
        expect(find.text('−46,16 €'), findsOneWidget);
      });
    }
  });

  group('Customer: rating', () {
    testWidgets('rate a completed request once', (tester) async {
      final backend = FakeBackend();
      backend.seedRequest(status: 'abgeschlossen')['can_review'] = true;
      await openAs(tester, '/anfragen/1', backend, token: 'token-customer', size: phoneSize);
      expect(find.text('Wie zufrieden waren Sie mit dem Auftrag?'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('review-submit')));
      expect(find.text('Bitte 1 bis 5 Sterne vergeben.'), findsOneWidget);
      expect(backend.reviewBodies, isEmpty);

      await tapVisible(tester, find.byKey(const ValueKey('star-4')));
      expect(tester.widget<IconButton>(find.byKey(const ValueKey('star-4'))).isSelected, isTrue);
      expect(tester.widget<IconButton>(find.byKey(const ValueKey('star-5'))).isSelected, isFalse);
      await enter(tester, 'review-comment', 'Pünktlich und sauber.');
      await tapVisible(tester, find.byKey(const ValueKey('review-submit')));

      expect(backend.reviewBodies.single.body, {'rating': 4, 'comment': 'Pünktlich und sauber.'});
      expect(find.text('Vielen Dank für Ihre Bewertung!'), findsOneWidget);
      expect(find.text('Ihre Bewertung'), findsOneWidget);
      expect(find.bySemanticsLabel('4 Sterne'), findsOneWidget);
      expect(find.byKey(const ValueKey('review-submit')), findsNothing);
      noLayoutErrors(tester, 'review phone');
    });

    testWidgets('no rating before completion; given rating is shown', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'in_arbeit');
      backend.seedRequest(status: 'abgeschlossen')['review'] = {'id': 1, 'request_id': 2, 'rating': 5, 'comment': 'Top!', 'created_at': '2026-11-28 10:00:00'};
      await openAs(tester, '/anfragen/1', backend, token: 'token-customer');
      expect(find.byKey(const ValueKey('review-form')), findsNothing);
      await openAs(tester, '/anfragen/2', backend, token: 'token-customer');
      expect(find.text('Top!'), findsOneWidget);
      expect(find.text('Bewertet am 28.11.2026'), findsOneWidget);
    });
  });

  group('Admin invoices', () {
    for (final (label, size) in [('phone', phoneSize), ('tablet', tabletSize), ('desktop', desktopSize)]) {
      testWidgets('list with status filters ($label)', (tester) async {
        final backend = withStorno()..seedInvoice();
        await openAs(tester, '/admin/rechnungen', backend, size: size);
        expect(find.byKey(const ValueKey('admin-invoice-1')), findsOneWidget);
        expect(find.byKey(const ValueKey('admin-invoice-3')), findsOneWidget);
        expect(find.text('Max Mustermann · BR-2026-000001\nStorno zu Rechnung RE-2026-00001'), findsOneWidget);
        noLayoutErrors(tester, 'invoices $label');

        await tapVisible(tester, find.byKey(const ValueKey('invoice-filter-storno')));
        expect(find.byKey(const ValueKey('admin-invoice-2')), findsOneWidget);
        expect(find.byKey(const ValueKey('admin-invoice-3')), findsNothing);
        expect(backend.requests.last.url.queryParameters['status'], 'storno');
      });
    }

    testWidgets('mark paid, then cancel with reason → Stornorechnung', (tester) async {
      final backend = FakeBackend()
        ..seedRequest()
        ..seedInvoice();
      await openAs(tester, '/admin/rechnungen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('invoice-paid')));
      expect(find.text('Rechnung RE-2026-00001 über 1.043,70 € wird als bezahlt markiert.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Bestätigen'));
      await tester.pumpAndSettle();
      expect(backend.invoicesPaid, [1]);
      expect(find.text('Bezahlt'), findsOneWidget);
      expect(find.byKey(const ValueKey('invoice-paid')), findsNothing);

      await tapVisible(tester, find.byKey(const ValueKey('invoice-cancel')));
      expect(find.text('Die Rechnung ist bereits bezahlt. Der Betrag muss dem Kunden erstattet werden.'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('cancel-reason')), 'Doppelt berechnet.');
      await tester.tap(find.byKey(const ValueKey('cancel-confirm')));
      await tester.pumpAndSettle();

      expect(backend.invoiceCancels.single.body, {'reason': 'Doppelt berechnet.'});
      expect(find.text('Stornorechnung RE-2026-00002 erstellt.'), findsOneWidget);
      expect(find.text('Stornorechnung RE-2026-00002'), findsWidgets);
      expect(find.text('Grund: Doppelt berechnet.'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('gross-total')), matching: find.text('-1.043,70 €')), findsOneWidget);
      expect(find.byKey(const ValueKey('invoice-cancel')), findsNothing);
      expect(find.byKey(const ValueKey('invoice-paid')), findsNothing);

      await tapVisible(tester, find.byKey(const ValueKey('invoice-cancels')));
      expect(find.text('Storniert'), findsOneWidget);
      expect(find.byKey(const ValueKey('invoice-cancelled-by')), findsOneWidget);
    });

    testWidgets('PDF opens through the short-lived link', (tester) async {
      final backend = FakeBackend()
        ..seedRequest()
        ..seedInvoice();
      final app = await openAs(tester, '/admin/rechnungen/1', backend, size: phoneSize);
      await tapVisible(tester, find.byKey(const ValueKey('invoice-pdf')));
      expect(app.links.opened.single.toString(), endsWith('/invoices/1/pdf?token=download-token'));
      noLayoutErrors(tester, 'invoice phone');
    });

    testWidgets('create from the accepted offer', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'angenommen');
      backend.seedOffer(status: 'angenommen');
      await openAs(tester, '/admin/anfragen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('new-invoice')));

      expect(find.text('Angebot AN-2026-000001 · 1.043,70 €'), findsOneWidget);
      expect(find.text('Spachtelarbeiten Q3, Wände'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('gross-total')), matching: find.text('1.043,70 €')), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('invoice-create')));
      expect(find.text('Die Rechnung über 1.043,70 € erhält die nächste Rechnungsnummer und wird Max Mustermann zugestellt. Danach kann sie nur noch storniert werden.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Rechnung erstellen').last);
      await tester.pumpAndSettle();

      expect(backend.invoiceCreates.single, {
        'request_id': 1,
        'offer_id': 1,
        'issue_date': formatApiDate(today()),
        'service_date': formatApiDate(today()),
        'due_date': formatApiDate(today().add(const Duration(days: 14))),
      });
      expect(find.text('Rechnung RE-2026-00001 erstellt.'), findsOneWidget);
      expect(find.byKey(const ValueKey('invoice-paid')), findsOneWidget);
    });

    testWidgets('create with own lines (no accepted offer)', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'in_arbeit');
      await openAs(tester, '/admin/rechnungen/neu?anfrage=1', backend, size: tabletSize);
      expect(find.text('Es gibt kein angenommenes Angebot ohne Rechnung. Bitte eigene Positionen erfassen.'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('invoice-create')));
      expect(find.text('Dieses Feld ist ein Pflichtfeld.'), findsOneWidget);
      expect(backend.invoiceCreates, isEmpty);

      await enter(tester, 'item-0-description', 'Nacharbeiten');
      await enter(tester, 'item-0-quantity', '2');
      await enter(tester, 'item-0-price', '55');
      await enter(tester, 'discount', '10');
      expect(find.descendant(of: find.byKey(const ValueKey('gross-total')), matching: find.text('117,81 €')), findsOneWidget);
      await enter(tester, 'invoice-notes', 'Danke!');
      await tapVisible(tester, find.byKey(const ValueKey('invoice-create')));
      await tester.tap(find.widgetWithText(FilledButton, 'Rechnung erstellen').last);
      await tester.pumpAndSettle();

      final body = backend.invoiceCreates.single;
      expect(body['offer_id'], isNull);
      expect(body['items'], [
        {'description': 'Nacharbeiten', 'quantity': 2, 'unit': 'stueck', 'unit_price': 55, 'item_type': 'leistung'},
      ]);
      expect(body['discount_percent'], 10);
      expect(body['notes'], 'Danke!');
      noLayoutErrors(tester, 'new invoice tablet');
    });
  });

  group('Admin ratings', () {
    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('average, distribution, filter ($label)', (tester) async {
        final backend = FakeBackend()
          ..seedRequest(status: 'abgeschlossen')
          ..seedReview(rating: 5, comment: 'Top!')
          ..seedReview(rating: 4, comment: 'Gut.');
        await openAs(tester, '/admin/bewertungen', backend, size: size);
        expect(find.text('Ø 4,5 von 5'), findsOneWidget);
        expect(find.text('2 Bewertungen'), findsOneWidget);
        expect(tester.widget<Text>(find.byKey(const ValueKey('review-dist-5'))).data, '1');
        expect(tester.widget<Text>(find.byKey(const ValueKey('review-dist-3'))).data, '0');
        expect(find.text('Top!'), findsOneWidget);
        expect(find.textContaining('Max Mustermann · BR-2026-000001'), findsNWidgets(2));
        noLayoutErrors(tester, 'reviews $label');

        await tapVisible(tester, find.byKey(const ValueKey('review-filter-4')));
        expect(find.text('Gut.'), findsOneWidget);
        expect(find.text('Top!'), findsNothing);
      });
    }

    testWidgets('dashboard KPI and the review on the request page', (tester) async {
      final backend = FakeBackend();
      backend.seedRequest(status: 'abgeschlossen');
      await openAs(tester, '/admin', backend);
      final kpi = find.byKey(const ValueKey('kpi-rating'));
      expect(find.descendant(of: kpi, matching: find.text('4,6 ★')), findsOneWidget);
      expect(find.descendant(of: kpi, matching: find.text('12 Bewertungen')), findsOneWidget);
      await tapVisible(tester, kpi);
      expect(find.text('Noch keine Bewertungen.'), findsOneWidget);

      backend.storedRequests.first['review'] = {'id': 1, 'request_id': 1, 'rating': 3, 'comment': 'Etwas spät.', 'created_at': '2026-11-28 10:00:00'};
      await openAs(tester, '/admin/anfragen/1', backend);
      expect(find.descendant(of: find.byKey(const ValueKey('request-review')), matching: find.text('Etwas spät.')), findsOneWidget);
    });
  });
}
