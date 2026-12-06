import 'package:brovial/core/storage/language_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  testWidgets('home grid shows the full catalog and opens a trade', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize);

    for (var id = 1; id <= seededServiceNames.length; id++) {
      final tile = find.byKey(ValueKey('service-card-$id'));
      if (id == 15) {
        expect(tile, findsNothing, reason: 'garden service retired');
        continue;
      }
      expect(tile, findsOneWidget, reason: 'service $id');
      expect(find.descendant(of: tile, matching: find.text(seededServiceNames[id - 1])), findsOneWidget);
    }
    expect(tester.takeException(), isNull);

    final trade = find.byKey(const ValueKey('service-card-3'));
    await tester.ensureVisible(trade);
    await tester.tap(trade);
    await tester.pumpAndSettle();
    expect(find.text(seededServiceNames[2]), findsWidgets);
    expect(find.byKey(const ValueKey('service-card-1')), findsNothing, reason: 'left the start page');
  });

  testWidgets('home actions stay available when services fail to load', (tester) async {
    final backend = FakeBackend()..failServicesTimes = 1;
    await pumpBrovialApp(tester, backend: backend, size: desktopSize);
    expect(find.byKey(const ValueKey('service-card-1')), findsNothing);
    expect(find.byKey(const ValueKey('home-start-request')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop shows the actions beside the heading and services underneath', (tester) async {
    final action = find.byKey(const ValueKey('home-start-request'));
    final tile = find.byKey(const ValueKey('service-card-1'));
    final title = find.text('Handwerker\nin deiner Nähe.', findRichText: true);
    await pumpBrovialApp(tester, size: desktopSize);
    expect(tester.getTopLeft(action).dx, greaterThan(tester.getBottomRight(title).dx));
    expect(tester.getTopLeft(tile).dy, greaterThan(tester.getBottomRight(action).dy));
    expect(find.text('Westbahnhof 5'), findsOneWidget);
    expect(find.text('Öffnungszeiten'), findsOneWidget);

    await pumpBrovialApp(tester, size: phoneSize);
    expect(tester.getTopLeft(tile).dy, greaterThan(tester.getBottomRight(action).dy));
    expect(find.text('Öffnungszeiten'), findsNothing);
  });

  for (final language in ['de', 'en']) {
    for (final width in [1024.0, 1200.0, 1360.0]) {
      for (final token in [null, 'token-customer', 'token-admin']) {
        testWidgets('app bar and hero fit: $language, ${width.toInt()} px, ${token ?? 'guest'}', (tester) async {
          await pumpBrovialApp(tester, size: Size(width, 800), storedToken: token, languageStorage: InMemoryLanguageStorage(language));
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('service-card-9')), findsOneWidget);
          expect(
            find.byTooltip(language == 'de' ? 'Menü öffnen' : 'Open menu'),
            width < (token == 'token-customer' ? 1360 : 1200) ? findsOneWidget : findsNothing,
          );
        });
      }
    }
  }
}
