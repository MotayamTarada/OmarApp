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
      testWidgets('renders hero, steps and all 15 public services ($label)', (tester) async {
        await pumpBrovialApp(tester, size: size);

        expect(find.byType(HomePage), findsOneWidget);
        final desktop = label == 'desktop';
        expect(find.text(desktop ? 'Alle Gewerke.\nEine App.' : 'Handwerker\nin deiner Nähe.', findRichText: true), findsOneWidget);
        expect(find.textContaining('Alle Gewerke.'), findsWidgets);
        expect(find.text(desktop ? "So funktioniert's" : 'In 3 Schritten zum Handwerker'), findsOneWidget);
        expect(find.text('Besichtigung buchen'), findsOneWidget);
        expect(find.byType(ServiceCard), findsNWidgets(15));
        for (final name in seededServiceNames.where((name) => name != 'Gartenarbeiten')) {
          expect(find.descendant(of: find.byType(ServiceCard), matching: find.text(name)), findsOneWidget, reason: name);
        }
        expect(find.text('Gartenarbeiten'), findsNothing);
        // No layout overflow or other exceptions at this size.
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a postal code fills the locality and opens the existing request flow', (tester) async {
      final lookedUp = <String>[];
      final app = await pumpBrovialApp(
        tester,
        size: phoneSize,
        postalCodeLookup: (zip) async {
          lookedUp.add(zip);
          return ['Berlin'];
        },
      );
      await tester.tap(find.text('Standort auswählen'));
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      final fields = find.descendant(of: dialog, matching: find.byType(TextFormField));
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.first, '1011');
      expect(lookedUp, isEmpty);
      await tester.enterText(fields.first, '10115');
      await tester.pumpAndSettle();
      expect(lookedUp, ['10115']);
      expect(tester.widget<TextFormField>(fields.last).controller!.text, 'Berlin');
      expect(find.text('In Google Maps prüfen'), findsNothing);
      final apply = find.text('Übernehmen');
      await tester.ensureVisible(apply);
      await tester.tap(apply);
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(find.text('Berlin'), findsOneWidget);
      expect(app.links.opened, isEmpty);
      await tester.tap(find.byKey(const ValueKey('home-start-request')));
      await tester.pumpAndSettle();
      expect(find.text('Welche Leistungen benötigen Sie?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the postal-code dialog supports several places and manual entries', (tester) async {
      await pumpBrovialApp(
        tester,
        size: phoneSize,
        postalCodeLookup: (zip) async => zip == '21335' ? ['Lüneburg', 'Reppenstedt'] : [],
      );
      await tester.tap(find.text('Standort auswählen'));
      await tester.pumpAndSettle();
      final fields = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextFormField));
      await tester.enterText(fields.first, '21335');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ActionChip, 'Lüneburg'));
      expect(tester.widget<TextFormField>(fields.last).controller!.text, 'Lüneburg');

      await tester.enterText(fields.first, '00000');
      await tester.pumpAndSettle();
      expect(find.text('Ort bitte manuell eingeben.'), findsOneWidget);
      await tester.enterText(fields.last, 'Projektort');
      await tester.tap(find.text('Übernehmen'));
      await tester.pumpAndSettle();
      expect(find.text('Projektort'), findsOneWidget);
    });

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
      expect(find.byType(ServiceCard), findsNWidgets(15));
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

  testWidgets('registration and customer orders have the same black logo bar', (tester) async {
    for (final size in [phoneSize, desktopSize]) {
      for (final (route, token) in [('/registrieren', null), ('/anfragen', 'token-customer')]) {
        await pumpBrovialApp(tester, size: size, initialLocation: route, storedToken: token);
        final bar = find.byType(AppBar);
        expect(tester.widget<AppBar>(bar).backgroundColor, const Color(0xFF111111));
        expect(find.descendant(of: bar, matching: find.text('Brovial')), findsOneWidget);
        expect(find.descendant(of: bar, matching: find.text('HANDWERK')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });

  group('Leistungen', () {
    testWidgets('tapping a service opens the request form at the questions of that trade', (tester) async {
      await pumpBrovialApp(tester, size: phoneSize);

      final card = find.widgetWithText(ServiceCard, 'Spachtelarbeiten Q1–Q4');
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();

      final header = find.byKey(const ValueKey('request-form-header'));
      expect(tester.getSize(header).height, lessThan(24));
      expect(find.text('Neue Anfrage'), findsNothing);
      expect(find.textContaining('Schritt 2 von 3'), findsNothing);
      expect(find.byKey(const ValueKey('question-5-25')), findsOneWidget);
      expect(find.text('Q1 – Stufe'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('old service page links open the form for that trade', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/leistungen/5');
      expect(find.byKey(const ValueKey('question-5-25')), findsOneWidget);
    });

    testWidgets('a link to a service that does not exist opens the service choice', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/leistungen/999');
      expect(find.text('Welche Leistungen benötigen Sie?'), findsOneWidget);
      expect(tester.takeException(), isNull);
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
    testWidgets('"Anfrage starten" opens the form for guests too (no login needed)', (tester) async {
      await pumpBrovialApp(tester);
      await tester.tap(find.byKey(const ValueKey('home-start-request')));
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

    testWidgets('a preselected service starts at its questions; „Zurück“ adds more trades', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/anfrage?leistung=5', storedToken: 'token-customer');
      expect(find.byKey(const ValueKey('question-5-25')), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Zurück'));
      await tester.pumpAndSettle();
      Checkbox box(int id) => tester.widget<Checkbox>(
            find.descendant(of: find.byKey(ValueKey('select-service-$id')), matching: find.byType(Checkbox)),
          );
      expect(box(5).value, isTrue);
      expect(box(6).value, isFalse);
    });

    testWidgets('home hero: „Referenzen“ button opens our work', (tester) async {
      await pumpBrovialApp(tester, size: phoneSize);
      final button = find.byKey(const ValueKey('hero-our-work'));
      expect(find.descendant(of: button, matching: find.text('Unsere Referenzen')), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('In 3 Schritten zum Handwerker'), findsNothing, reason: 'left the start page');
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

      // The appearance card pushed the button below the fold.
      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Abmelden'));
      await tester.pumpAndSettle();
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
