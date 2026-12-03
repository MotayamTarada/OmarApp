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

/// Contact details of a guest (last step, only without login).
Future<void> fillContact(WidgetTester tester, {String email = 'erika@example.de'}) async {
  await enterVisible(tester, find.byKey(const ValueKey('detail-first_name')), 'Erika');
  await enterVisible(tester, find.byKey(const ValueKey('detail-last_name')), 'Musterfrau');
  await enterVisible(tester, find.byKey(const ValueKey('detail-email')), email);
  await enterVisible(tester, find.byKey(const ValueKey('detail-phone')), '+49 170 1234567');
}

void main() {
  testWidgets('guest sends a request without an account; photos are uploaded', (tester) async {
    final app = await pumpBrovialApp(tester, size: phoneSize);

    await tapVisible(tester, find.widgetWithText(FilledButton, 'Anfrage starten').first);
    expect(find.text('Neue Anfrage'), findsOneWidget, reason: 'the form opens without login');

    await fillRequestAsGuest(tester);
    expect(find.byKey(const ValueKey('form-guest-info')), findsOneWidget);
    expect(find.byKey(const ValueKey('form-contact')), findsOneWidget, reason: 'guests give name, email and phone');
    expect(find.widgetWithText(FilledButton, 'Anfrage senden'), findsOneWidget);

    // Contact details are required and checked before sending.
    await tapVisible(tester, next);
    expect(find.text('Dieses Feld ist ein Pflichtfeld.'), findsNWidgets(4));
    expect(app.backend.guestRequests, isEmpty);
    await fillContact(tester, email: 'keine-mail');
    await tapVisible(tester, next);
    expect(find.text('Bitte eine gültige E-Mail-Adresse eingeben.'), findsOneWidget);
    await enterVisible(tester, find.byKey(const ValueKey('detail-email')), 'erika@example.de');
    await enterVisible(tester, find.byKey(const ValueKey('detail-phone')), 'abc');
    await tapVisible(tester, next);
    expect(find.text('Bitte eine gültige Telefonnummer eingeben.'), findsOneWidget);
    await enterVisible(tester, find.byKey(const ValueKey('detail-phone')), '+49 170 1234567');

    app.picker.nextPick = [FakeMediaPicker.file('bad.jpg', size: 1024 * 1024, mimeType: 'image/jpeg')];
    await tapVisible(tester, find.text('Fotos oder Videos wählen'));
    await tapVisible(tester, next);

    expect(find.text('Vielen Dank! Ihre Anfrage ist eingegangen.'), findsOneWidget);
    expect(find.textContaining('melden uns per Telefon oder E-Mail'), findsOneWidget);
    final body = app.backend.guestRequests.single;
    expect(body['first_name'], 'Erika');
    expect(body['email'], 'erika@example.de');
    expect(body['phone'], '+49 170 1234567');
    expect(body['street'], 'Gastweg 3');
    expect(((body['services'] as List).single as Map)['service_id'], 5);
    expect(app.backend.submittedRequests, isEmpty, reason: 'not the logged-in endpoint');
    expect(app.backend.uploads.map((u) => u.filename), ['bad.jpg']);
    expect(app.backend.uploadAuth.single, 'Bearer token-guest', reason: 'uploaded with the guest\'s upload token');
    expect(await app.storage.readToken(), isNull, reason: 'still not logged in');
    expect(find.byKey(const ValueKey('guest-create-account')), findsOneWidget);
    expect(find.text('Zu meinen Anfragen'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('after sending, creating an account takes the request over', (tester) async {
    final app = await pumpBrovialApp(tester, initialLocation: '/anfrage', size: desktopSize);
    await fillRequestAsGuest(tester);
    await fillContact(tester);
    await tapVisible(tester, next);

    await tapVisible(tester, find.byKey(const ValueKey('guest-create-account')));
    expect(find.widgetWithText(TextFormField, 'Erika'), findsOneWidget, reason: 'filled in from the request');
    expect(find.widgetWithText(TextFormField, 'erika@example.de'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Sicher123');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Konto erstellen'));

    final registration = app.backend.registrations.single;
    expect(registration['guest_claim_token'], 'claim-123');
    expect(registration['email'], 'erika@example.de');
    expect(registration['street'], 'Gastweg 3');
    expect(await app.storage.readToken(), 'token-new');
    expect(find.text('Meine Anfragen'), findsWidgets, reason: 'lands on the own requests');
  });

  testWidgets('registering with another email sends no claim token', (tester) async {
    final app = await pumpBrovialApp(tester, initialLocation: '/anfrage', size: desktopSize);
    await fillRequestAsGuest(tester);
    await fillContact(tester);
    await tapVisible(tester, next);
    await tapVisible(tester, find.byKey(const ValueKey('guest-create-account')));
    await tester.enterText(find.widgetWithText(TextFormField, 'erika@example.de'), 'andere@example.de');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Sicher123');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Konto erstellen'));
    expect(app.backend.registrations.single.containsKey('guest_claim_token'), isFalse);
  });

  testWidgets('an email that already has an account: error at the field, log in instead', (tester) async {
    final app = await pumpBrovialApp(tester, initialLocation: '/anfrage', size: phoneSize);
    await fillRequestAsGuest(tester);
    await fillContact(tester, email: 'kunde@brovial.de');
    await tapVisible(tester, next);
    expect(find.text('Diese E-Mail-Adresse ist bereits registriert. Bitte melden Sie sich an, um die Anfrage zu senden.'), findsOneWidget);
    expect(find.text('Vielen Dank! Ihre Anfrage ist eingegangen.'), findsNothing);

    await tapVisible(tester, find.byKey(const ValueKey('form-guest-login')));
    expect(find.text('Willkommen zurück bei BROVIAL.'), findsOneWidget);
    expect(
      find.text('Ihre Anfrage ist fertig ausgefüllt. Melden Sie sich an oder erstellen Sie ein Konto, danach wird sie automatisch gesendet.'),
      findsOneWidget,
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'kunde@brovial.de');
    await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Kunde!2026');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Anmelden'));

    expect(find.text('Vielen Dank! Ihre Anfrage ist eingegangen.'), findsOneWidget);
    expect(app.backend.submittedRequests.single['street'], 'Gastweg 3', reason: 'sent from the account after login');
    expect(find.text('Zu meinen Anfragen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the kept request survives a detour and is dropped on logout', (tester) async {
    final app = await pumpBrovialApp(tester, initialLocation: '/anfrage', size: desktopSize);
    await fillRequestAsGuest(tester);
    await tapVisible(tester, find.byKey(const ValueKey('form-guest-login')));
    expect(find.text('Willkommen zurück bei BROVIAL.'), findsOneWidget);

    // Detour via the start page: the entries are still there.
    await tapVisible(tester, find.byType(BrovialLogo).first);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Anfrage starten').first);
    expect(find.text('Ort, Termin und Beschreibung'), findsOneWidget);
    expect(find.text('Gastweg 3'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('form-guest-login')));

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
    expect(find.text('Your contact details'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Send request'), findsOneWidget);
    expect(find.textContaining('You can send the request without an account.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admins are still kept out of the customer form', (tester) async {
    await pumpBrovialApp(tester, initialLocation: '/anfrage', storedToken: 'token-admin');
    expect(find.text('Neue Anfrage'), findsNothing);
  });
}
