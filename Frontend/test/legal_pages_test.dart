import 'package:brovial/core/storage/language_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  testWidgets('/impressum: company, register, VAT id; German only, no note in German', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize, initialLocation: '/impressum');
    expect(find.byKey(const ValueKey('legal-imprint')), findsOneWidget);
    expect(find.text('Impressum'), findsWidgets);
    expect(find.textContaining('HRB 212273'), findsOneWidget);
    expect(find.textContaining('DE454868990'), findsOneWidget);
    expect(find.text('Vertreten durch den Geschäftsführer: Omar Taradeh'), findsOneWidget);
    expect(find.byKey(const ValueKey('legal-language-note')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/impressum in English: note that the text exists only in German', (tester) async {
    await pumpBrovialApp(tester, size: phoneSize, initialLocation: '/impressum', languageStorage: InMemoryLanguageStorage('en'));
    expect(find.text('This text is only available in German.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/agb in German: English terms with a note', (tester) async {
    await pumpBrovialApp(tester, size: phoneSize, initialLocation: '/agb');
    expect(find.byKey(const ValueKey('legal-terms')), findsOneWidget);
    expect(find.text('Dieser Text liegt nur auf Englisch vor.'), findsOneWidget);
    expect(find.text('1. Scope and acceptance'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/datenschutz: German first, English below; no generator notes', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize, initialLocation: '/datenschutz');
    final german = tester.getTopLeft(find.text('Datenschutzerklärung'));
    final english = tester.getTopLeft(find.text('Privacy Policy', skipOffstage: false));
    expect(german.dy, lessThan(english.dy));
    expect(find.byKey(const ValueKey('legal-language-note')), findsNothing);
    expect(find.textContaining('Datenschutzgenerator', skipOffstage: false), findsNothing);
    expect(find.textContaining('Fußbereich', skipOffstage: false), findsNothing);
  });

  testWidgets('/datenschutz in English: English text first', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize, initialLocation: '/datenschutz', languageStorage: InMemoryLanguageStorage('en'));
    final english = tester.getTopLeft(find.text('Privacy Policy'));
    final german = tester.getTopLeft(find.text('Datenschutzerklärung', skipOffstage: false));
    expect(english.dy, lessThan(german.dy));
  });

  testWidgets('/datenschutz: a source link opens in the browser', (tester) async {
    final app = await pumpBrovialApp(tester, size: desktopSize, initialLocation: '/datenschutz');
    final link = find.text('https://www.e-recht24.de', skipOffstage: false);
    await tester.scrollUntilVisible(link, 600);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(app.links.opened.single.toString(), 'https://www.e-recht24.de');
  });
}
