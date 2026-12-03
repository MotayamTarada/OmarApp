import 'package:brovial/core/storage/language_storage.dart';
import 'package:brovial/core/widgets/brovial_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Finder inQuestion(String key, Finder matching) => find.descendant(of: find.byKey(ValueKey(key)), matching: matching);

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterVisible(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

final next = find.byKey(const ValueKey('form-primary'));

/// As a guest: service 5, its two required answers, address. Ends on step 3.
Future<void> fillRequestAsGuest(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const ValueKey('select-service-5')));
  await tapVisible(tester, next);
  await tapVisible(tester, inQuestion('question-5-25', find.text('Q2 – Stufe')));
  await enterVisible(tester, inQuestion('question-5-26', find.byType(TextFormField)), '42,5');
  await tapVisible(tester, next);
  await enterVisible(tester, find.byKey(const ValueKey('detail-street')), 'Gastweg 3');
  await enterVisible(tester, find.byKey(const ValueKey('detail-zip')), '10115');
  await enterVisible(tester, find.byKey(const ValueKey('detail-city')), 'Berlin');
}

void main() {
  testWidgets('guest fills in the request, logs in at the end, request is sent', (tester) async {
    final app = await pumpBrovialApp(tester, size: phoneSize);

    await tapVisible(tester, find.widgetWithText(FilledButton, 'Anfrage starten').first);
    expect(find.text('Neue Anfrage'), findsOneWidget, reason: 'the form opens without login');
    expect(find.text('Willkommen zurück bei BROVIAL.'), findsNothing);

    await fillRequestAsGuest(tester);
    expect(find.byKey(const ValueKey('form-guest-info')), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Anmelden & senden'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Missing city: checked before leaving the form.
    await enterVisible(tester, find.byKey(const ValueKey('detail-city')), '');
    await tapVisible(tester, next);
    expect(find.text('Dieses Feld ist ein Pflichtfeld.'), findsOneWidget);
    expect(find.text('Willkommen zurück bei BROVIAL.'), findsNothing);
    await enterVisible(tester, find.byKey(const ValueKey('detail-city')), 'Berlin');

    app.picker.nextPick = [FakeMediaPicker.file('bad.jpg', size: 1024 * 1024, mimeType: 'image/jpeg')];
    await tapVisible(tester, find.text('Fotos oder Videos wählen'));
    expect(find.text('bad.jpg'), findsOneWidget);

    await tapVisible(tester, next);
    expect(find.text('Willkommen zurück bei BROVIAL.'), findsOneWidget);
    expect(
      find.text('Ihre Anfrage ist fertig ausgefüllt. Melden Sie sich an oder erstellen Sie ein Konto, danach wird sie automatisch gesendet.'),
      findsOneWidget,
    );
    expect(app.backend.submittedRequests, isEmpty);

    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'kunde@brovial.de');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Kunde!2026');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Anmelden'));

    expect(find.text('Vielen Dank! Ihre Anfrage ist eingegangen.'), findsOneWidget);
    final body = app.backend.submittedRequests.single;
    expect(body['street'], 'Gastweg 3', reason: 'the guest entries, not the profile address');
    expect(body['city'], 'Berlin');
    expect(((body['services'] as List).single as Map)['service_id'], 5);
    expect(app.backend.uploads.map((u) => u.filename), ['bad.jpg'], reason: 'photos picked as a guest are uploaded after login');
    expect(await app.storage.readToken(), 'token-customer');
    expect(tester.takeException(), isNull);
  });

  testWidgets('guest can create an account instead; the request is sent after sign-up', (tester) async {
    final app = await pumpBrovialApp(tester, initialLocation: '/anfrage', size: desktopSize);
    await fillRequestAsGuest(tester);
    await tapVisible(tester, next);

    await tapVisible(tester, find.text('Jetzt registrieren'));
    expect(
      find.text('Ihre Anfrage ist fertig ausgefüllt. Melden Sie sich an oder erstellen Sie ein Konto, danach wird sie automatisch gesendet.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextFormField, 'Firma (optional)'), findsNothing);

    await tester.enterText(find.widgetWithText(TextFormField, 'Vorname'), 'Erika');
    await tester.enterText(find.widgetWithText(TextFormField, 'Nachname'), 'Musterfrau');
    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'erika@example.de');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Sicher123');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Konto erstellen'));

    expect(find.text('Vielen Dank! Ihre Anfrage ist eingegangen.'), findsOneWidget);
    expect(app.backend.submittedRequests.single['zip'], '10115');
  });

  testWidgets('the kept request survives a detour and is dropped on logout', (tester) async {
    final app = await pumpBrovialApp(tester, initialLocation: '/anfrage', size: desktopSize);
    await fillRequestAsGuest(tester);
    await tapVisible(tester, next);
    expect(find.text('Willkommen zurück bei BROVIAL.'), findsOneWidget);

    // Detour via the start page: the entries are still there.
    await tapVisible(tester, find.byType(BrovialLogo).first);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Anfrage starten').first);
    expect(find.text('Ort, Termin und Beschreibung'), findsOneWidget);
    expect(find.text('Gastweg 3'), findsOneWidget);
    await tapVisible(tester, next);

    // An admin logs in on this device: no customer request is sent …
    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'admin@brovial.de');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Admin!2026');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Anmelden'));
    expect(app.backend.submittedRequests, isEmpty);

    // … and after logout the guest's entries are gone.
    await tapVisible(tester, find.byTooltip('Mein Konto'));
    await tapVisible(tester, find.text('Abmelden'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Anfrage starten').first);
    expect(find.text('Welche Leistungen benötigen Sie?'), findsOneWidget);
    expect(find.text('Gastweg 3'), findsNothing);
  });

  testWidgets('English texts', (tester) async {
    await pumpBrovialApp(tester, initialLocation: '/anfrage', size: phoneSize, languageStorage: InMemoryLanguageStorage('en'));
    await fillRequestAsGuest(tester);
    expect(find.widgetWithText(FilledButton, 'Sign in & send'), findsOneWidget);
    await tapVisible(tester, next);
    expect(find.text('Your request is filled in. Sign in or create an account and it will be sent automatically.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admins are still kept out of the customer form', (tester) async {
    await pumpBrovialApp(tester, initialLocation: '/anfrage', storedToken: 'token-admin');
    expect(find.text('Neue Anfrage'), findsNothing);
  });
}
