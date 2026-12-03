import 'package:brovial/core/widgets/not_connected_badge.dart';
import 'package:brovial/features/catalog/widgets/service_card.dart';
import 'package:brovial/features/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  group('Startseite', () {
    for (final (label, size) in [
      ('phone', phoneSize),
      ('tablet', tabletSize),
      ('desktop', desktopSize),
    ]) {
      testWidgets('renders hero, steps and all 16 services ($label)', (tester) async {
        await pumpBrovialApp(tester, size: size);

        expect(find.byType(HomePage), findsOneWidget);
        expect(find.text('HANDWERK AUS EINER HAND'), findsOneWidget);
        expect(find.textContaining('Alle Gewerke.'), findsWidgets);
        expect(find.text("So funktioniert's"), findsOneWidget);
        expect(find.text('Unsere Leistungen'), findsOneWidget);
        expect(find.byType(ServiceCard), findsNWidgets(16));
        for (final name in seededServiceNames) {
          expect(find.descendant(of: find.byType(ServiceCard), matching: find.text(name)), findsOneWidget, reason: name);
        }
        // No layout overflow or other exceptions at this size.
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('never offers Malerarbeiten or Streichen', (tester) async {
      await pumpBrovialApp(tester);
      expect(find.textContaining(RegExp('maler|streich', caseSensitive: false)), findsNothing);
    });

    testWidgets('UI is German (Material widgets included)', (tester) async {
      await pumpBrovialApp(tester, size: phoneSize);
      final context = tester.element(find.byType(HomePage));
      expect(Localizations.localeOf(context).languageCode, 'de');
      expect(MaterialLocalizations.of(context).okButtonLabel, 'OK');
      expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Abbrechen');
    });

    testWidgets('desktop shows inline navigation, phone a menu drawer', (tester) async {
      await pumpBrovialApp(tester, size: desktopSize);
      expect(find.widgetWithText(TextButton, 'Leistungen'), findsOneWidget);
      expect(find.byTooltip('Menü öffnen'), findsNothing);

      await pumpBrovialApp(tester, size: phoneSize);
      expect(find.widgetWithText(TextButton, 'Leistungen'), findsNothing);
      await tester.tap(find.byTooltip('Menü öffnen'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Leistungen'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Anmelden'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Registrieren'), findsOneWidget);
    });

    testWidgets('server error shows message and retry loads the catalog', (tester) async {
      final backend = FakeBackend()..failServicesTimes = 1;
      await pumpBrovialApp(tester, backend: backend);

      expect(find.text('Die Leistungen konnten nicht geladen werden.'), findsOneWidget);
      expect(find.text('Interner Serverfehler.'), findsOneWidget);
      expect(find.byType(ServiceCard), findsNothing);

      await tester.ensureVisible(find.text('Erneut versuchen'));
      await tester.tap(find.text('Erneut versuchen'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceCard), findsNWidgets(16));
    });

    testWidgets('offline shows the network message', (tester) async {
      final backend = FakeBackend()..offline = true;
      await pumpBrovialApp(tester, backend: backend);
      expect(
        find.text('Keine Verbindung zum Server. Bitte prüfen Sie Ihre Internetverbindung.'),
        findsOneWidget,
      );
    });
  });

  group('Leistungen', () {
    testWidgets('tapping a service opens its detail page with form questions', (tester) async {
      await pumpBrovialApp(tester, size: phoneSize);

      final card = find.widgetWithText(ServiceCard, 'Spachtelarbeiten Q1–Q4');
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();

      expect(find.text('Beschreibung von Spachtelarbeiten Q1–Q4.'), findsOneWidget);
      expect(find.text('Das fragen wir in der Anfrage ab'), findsOneWidget);
      expect(find.text('Qualitätsstufe'), findsOneWidget);
      expect(find.text('Einfachauswahl'), findsOneWidget);
      expect(find.text('4 Auswahlmöglichkeiten'), findsOneWidget);
      expect(find.text('Angabe in m²'), findsOneWidget);
      expect(find.text('Ja / Nein'), findsOneWidget);
      expect(find.text('Pflichtangabe'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('unknown service id shows 404 page', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/leistungen/999');
      expect(find.text('Seite nicht gefunden'), findsOneWidget);
    });

    testWidgets('unknown route shows 404 page with way home', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/gibt-es-nicht');
      expect(find.text('404'), findsOneWidget);
      await tester.tap(find.text('Zur Startseite'));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    });
  });

  group('Login und geschützte Seiten', () {
    testWidgets('"Anfrage starten" opens the form for guests too (login comes last)', (tester) async {
      await pumpBrovialApp(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Anfrage starten').first);
      await tester.pumpAndSettle();
      expect(find.text('Neue Anfrage'), findsOneWidget);
      expect(find.text('Welche Leistungen benötigen Sie?'), findsOneWidget);
      expect(find.text('Willkommen zurück bei BROVIAL.'), findsNothing);
    });

    testWidgets('a protected page requires login, then returns there', (tester) async {
      final app = await pumpBrovialApp(tester, initialLocation: '/anfragen');
      expect(find.text('Willkommen zurück bei BROVIAL.'), findsOneWidget);
      expect(find.text('Bitte melden Sie sich an, um fortzufahren.'), findsOneWidget);

      await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'kunde@brovial.de');
      await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Kunde!2026');
      await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
      await tester.pumpAndSettle();

      expect(find.text('Willkommen, Max!'), findsOneWidget);
      expect(find.text('Willkommen zurück bei BROVIAL.'), findsNothing);
      expect(await app.storage.readToken(), 'token-customer');
    });

    testWidgets('"Anfrage für dieses Gewerk starten" preselects the service', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/anfrage?leistung=5', storedToken: 'token-customer');
      Checkbox box(int id) => tester.widget<Checkbox>(
            find.descendant(of: find.byKey(ValueKey('select-service-$id')), matching: find.byType(Checkbox)),
          );
      expect(box(5).value, isTrue);
      expect(box(6).value, isFalse);
    });

    testWidgets('service page: tapping a question card starts a request for that trade', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/leistungen/5', storedToken: 'token-customer');
      expect(find.text('Tippen Sie auf eine Frage, um direkt eine Anfrage für dieses Gewerk zu starten.'), findsOneWidget);
      final cards = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('question-preview-'));
      expect(cards, findsWidgets);
      await tester.ensureVisible(cards.first);
      await tester.pumpAndSettle();
      await tester.tap(cards.first);
      await tester.pumpAndSettle();
      final box = tester.widget<Checkbox>(
        find.descendant(of: find.byKey(const ValueKey('select-service-5')), matching: find.byType(Checkbox)),
      );
      expect(box.value, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('service page: second "start request" button below the questions', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/leistungen/5', storedToken: 'token-customer');
      final button = find.byKey(const ValueKey('service-start-request-bottom'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('select-service-5')), findsOneWidget);
    });

    testWidgets('home hero: „Referenzen“ button opens our work', (tester) async {
      await pumpBrovialApp(tester, size: phoneSize);
      final button = find.byKey(const ValueKey('hero-our-work'));
      expect(find.descendant(of: button, matching: find.text('Referenzen')), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text("So funktioniert's"), findsNothing, reason: 'left the start page');
      expect(tester.takeException(), isNull);
    });

    testWidgets('client-side validation runs before any request', (tester) async {
      final app = await pumpBrovialApp(tester, initialLocation: '/login');
      await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
      await tester.pumpAndSettle();

      expect(find.text('Dieses Feld ist ein Pflichtfeld.'), findsNWidgets(2));
      expect(app.backend.requests.where((r) => r.url.path.endsWith('/auth/login')), isEmpty);

      await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'keine-mail');
      await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
      await tester.pumpAndSettle();
      expect(find.text('Bitte eine gültige E-Mail-Adresse eingeben.'), findsOneWidget);
    });

    testWidgets('wrong password shows the server message', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/login');
      await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'kunde@brovial.de');
      await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'falsch');
      await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
      await tester.pumpAndSettle();
      expect(find.text('E-Mail oder Passwort ist falsch.'), findsOneWidget);
      expect(find.text('Willkommen zurück bei BROVIAL.'), findsOneWidget);
    });

    testWidgets('locked account shows the 429 message', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/login');
      await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'gesperrt@example.de');
      await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'egal1234');
      await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Zu viele fehlgeschlagene Anmeldeversuche'), findsOneWidget);
    });

    testWidgets('stored token restores the session; logout clears it', (tester) async {
      final app = await pumpBrovialApp(tester, initialLocation: '/konto', storedToken: 'token-customer');

      expect(find.text('Mein Konto'), findsOneWidget);
      expect(find.text('kunde@brovial.de'), findsOneWidget);
      expect(find.text('Beispielweg 12, 10437 Berlin'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Abmelden'));
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Sie wurden abgemeldet.'), findsOneWidget);
      expect(await app.storage.readToken(), isNull);
    });

    testWidgets('admin area: customer is sent home, admin sees the connected dashboard', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/admin', storedToken: 'token-customer');
      expect(find.byType(HomePage), findsOneWidget);

      await pumpBrovialApp(tester, initialLocation: '/admin', storedToken: 'token-admin');
      expect(find.text('Anfragen nach Status'), findsOneWidget);
      expect(find.byType(NotConnectedBadge), findsNothing);
    });

    testWidgets('step 7 pages are connected now: no "Noch nicht angebunden" badge', (tester) async {
      for (final (path, empty) in [
        ('/angebote', 'Sie haben noch keine Angebote erhalten.'),
        ('/termine', 'Noch keine Termine. Nach Annahme eines Angebots können Sie einen Termin anfragen.'),
        ('/nachrichten', 'Sie haben noch keine Anfragen gestellt.'),
        ('/rechnungen', 'Sie haben noch keine Rechnungen.'),
        ('/benachrichtigungen', 'Keine Benachrichtigungen.'),
      ]) {
        await pumpBrovialApp(tester, initialLocation: path, storedToken: 'token-customer');
        expect(find.byType(NotConnectedBadge), findsNothing, reason: path);
        expect(find.text(empty), findsOneWidget, reason: path);
      }
    });

    testWidgets('admins are kept out of customer pages', (tester) async {
      for (final path in ['/angebote', '/termine', '/nachrichten', '/rechnungen']) {
        await pumpBrovialApp(tester, initialLocation: path, storedToken: 'token-admin');
        expect(find.byType(HomePage), findsOneWidget, reason: path);
      }
    });
  });

  group('Registrierung', () {
    testWidgets('validates password rules on the client; no address fields', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/registrieren', size: phoneSize);
      for (final label in ['Firma (optional)', 'Straße und Hausnummer (optional)', 'PLZ (optional)', 'Ort (optional)']) {
        expect(find.widgetWithText(TextFormField, label), findsNothing, reason: label);
      }

      await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'nurbuchstaben');
      final submit = find.widgetWithText(FilledButton, 'Konto erstellen');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(
        find.text('Das Passwort muss mindestens einen Buchstaben und eine Ziffer enthalten.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('server field error (409) appears under the email field', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/registrieren');

      await tester.enterText(find.widgetWithText(TextFormField, 'Vorname'), 'Erika');
      await tester.enterText(find.widgetWithText(TextFormField, 'Nachname'), 'Musterfrau');
      await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'vergeben@example.de');
      await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Sicher123');
      final submit = find.widgetWithText(FilledButton, 'Konto erstellen');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.text('Diese E-Mail-Adresse ist bereits registriert.'), findsOneWidget);
      expect(find.text('Bitte überprüfen Sie Ihre Eingaben.'), findsOneWidget);
    });

    testWidgets('successful registration logs in and goes home', (tester) async {
      final app = await pumpBrovialApp(tester, initialLocation: '/registrieren');

      await tester.enterText(find.widgetWithText(TextFormField, 'Vorname'), 'Erika');
      await tester.enterText(find.widgetWithText(TextFormField, 'Nachname'), 'Musterfrau');
      await tester.enterText(find.widgetWithText(TextFormField, 'E-Mail-Adresse'), 'erika@example.de');
      await tester.enterText(find.widgetWithText(TextFormField, 'Passwort'), 'Sicher123');
      final submit = find.widgetWithText(FilledButton, 'Konto erstellen');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Willkommen, Erika!'), findsOneWidget);
      expect(await app.storage.readToken(), 'token-new');
    });
  });
}
