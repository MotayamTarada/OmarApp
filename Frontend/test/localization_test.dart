import 'dart:convert';
import 'dart:io';

import 'package:brovial/core/formatting.dart';
import 'package:brovial/core/storage/language_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Map<String, dynamic> arb(String lang) => jsonDecode(File('lib/core/l10n/app_$lang.arb').readAsStringSync()) as Map<String, dynamic>;

Set<String> placeholders(String text) => RegExp(r'\{(\w+)[,}]').allMatches(text).map((m) => m.group(1)!).toSet();

void noLayoutErrors(WidgetTester tester, String where) =>
    expect(tester.takeException(), isNull, reason: 'layout error at: $where');

Future<void> chooseLanguage(WidgetTester tester, String code) async {
  await tester.tap(find.byKey(const ValueKey('language-switch')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('language-$code')));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => setFormattingLanguage('de'));

  group('Translations', () {
    test('English has every German text with the same placeholders', () {
      final de = arb('de');
      final en = arb('en');
      final keys = de.keys.where((k) => !k.startsWith('@')).toSet();
      expect(en.keys.where((k) => !k.startsWith('@')).toSet(), keys);
      for (final k in keys) {
        expect(placeholders(en[k] as String), placeholders(de[k] as String), reason: k);
        expect((en[k] as String).trim(), isNotEmpty, reason: k);
      }
      expect(en['@@locale'], 'en');
    });

    test('dates follow the language, numbers stay German', () {
      final start = DateTime(2026, 12, 2, 8);
      final end = DateTime(2026, 12, 2, 12);
      expect(formatTimeRange(start, end), 'Mi., 02.12.2026, 08:00–12:00 Uhr');
      expect(formatMonthYear(start), 'Dezember 2026');
      setFormattingLanguage('en');
      expect(formatTimeRange(start, end), 'Wed, 02.12.2026, 08:00–12:00');
      expect(formatMonthYear(start), 'December 2026');
      expect(weekdayShortNames.first, 'Mon');
      expect(formatEuro(104370), '1.043,70 €');
    });
  });

  group('Language switch', () {
    testWidgets('German by default, English on request, remembered', (tester) async {
      final storage = InMemoryLanguageStorage();
      await pumpBrovialApp(tester, languageStorage: storage, size: phoneSize);
      expect(find.text('Anfrage starten'), findsWidgets);
      await tester.tap(find.byTooltip('Menü öffnen'));
      await tester.pumpAndSettle();
      expect(find.text('DE'), findsOneWidget);
      noLayoutErrors(tester, 'home de phone');

      await chooseLanguage(tester, 'en');
      expect(find.text('EN'), findsOneWidget);
      tester.state<ScaffoldState>(find.byType(Scaffold).first).closeEndDrawer();
      await tester.pumpAndSettle();
      expect(find.text('Start a request'), findsWidgets);
      expect(find.text('Anfrage starten'), findsNothing);
      expect(storage.value, 'en');
      noLayoutErrors(tester, 'home en phone');

      // Next start: English again.
      await pumpBrovialApp(tester, languageStorage: storage);
      expect(find.text('Find a tradesperson in 3 steps'), findsOneWidget);

      await chooseLanguage(tester, 'de');
      expect(find.text('In 3 Schritten zum Handwerker'), findsOneWidget);
      expect(storage.value, 'de');
    });

    testWidgets('date picker and validation messages in English', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/login', languageStorage: InMemoryLanguageStorage('en'));
      expect(find.text('Welcome back to BROVIAL.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
      await tester.pumpAndSettle();
      expect(find.text('This field is required.'), findsWidgets);
    });
  });

  group('English layout', () {
    FakeBackend backend() {
      final b = FakeBackend()
        ..seedRequest(status: 'abgeschlossen')
        ..seedOffer()
        ..seedInvoice()
        ..seedReview(rating: 5, comment: 'Great.');
      final wednesday = startOfWeek(today()).add(const Duration(days: 2));
      b.seedAdminAppointment(start: DateTime(wednesday.year, wednesday.month, wednesday.day, 8), end: DateTime(wednesday.year, wednesday.month, wednesday.day, 12), employeeId: 2);
      b.storedRequests.first['can_review'] = true;
      return b;
    }

    const customerPages = ['/', '/leistungen', '/anfrage', '/anfragen', '/anfragen/1', '/angebote/1', '/termine', '/rechnungen/1', '/benachrichtigungen'];
    const adminPages = [
      '/admin', '/admin/anfragen', '/admin/anfragen/1', '/admin/anfragen/1/angebot', '/admin/kunden', '/admin/termine', '/admin/termine/1',
      '/admin/mitarbeiter', '/admin/mitarbeiter/2', '/admin/leistungen', '/admin/leistungen/1', '/admin/rechnungen', '/admin/rechnungen/1',
      '/admin/nachrichten', '/admin/bewertungen',
    ];

    for (final (label, size) in [('phone', phoneSize), ('tablet', tabletSize), ('desktop', desktopSize)]) {
      testWidgets('customer pages ($label)', (tester) async {
        final b = backend();
        for (final page in customerPages) {
          await pumpBrovialApp(tester, backend: b, initialLocation: page, storedToken: 'token-customer', size: size, languageStorage: InMemoryLanguageStorage('en'));
          if (page != '/' || label != 'phone') {
            expect(find.text('EN'), findsOneWidget, reason: page);
          }
          noLayoutErrors(tester, '$page $label');
        }
        await pumpBrovialApp(tester, backend: b, initialLocation: '/anfragen/1', storedToken: 'token-customer', size: size, languageStorage: InMemoryLanguageStorage('en'));
        expect(find.text('How satisfied were you with the job?'), findsOneWidget);
      });

      testWidgets('admin pages ($label)', (tester) async {
        final b = backend();
        for (final page in adminPages) {
          await pumpBrovialApp(tester, backend: b, initialLocation: page, storedToken: 'token-admin', size: size, languageStorage: InMemoryLanguageStorage('en'));
          noLayoutErrors(tester, '$page $label');
        }
        await pumpBrovialApp(tester, backend: b, initialLocation: '/admin', storedToken: 'token-admin', size: size, languageStorage: InMemoryLanguageStorage('en'));
        expect(find.text('Requests by status'), findsOneWidget);
        expect(find.text('Customer rating'), findsOneWidget);
      });
    }
  });
}
