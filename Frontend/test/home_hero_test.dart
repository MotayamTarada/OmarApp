import 'package:brovial/core/storage/language_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  testWidgets('hero shows the first 9 services with names and opens them', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize);

    for (var id = 1; id <= 9; id++) {
      final tile = find.byKey(ValueKey('hero-service-$id'));
      expect(tile, findsOneWidget, reason: 'service $id');
      expect(find.descendant(of: tile, matching: find.text(seededServiceNames[id - 1])), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('hero-service-10')), findsNothing, reason: 'at most 9 tiles');
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('hero-service-3')));
    await tester.pumpAndSettle();
    expect(find.text(seededServiceNames[2]), findsWidgets);
    expect(find.byKey(const ValueKey('hero-service-1')), findsNothing, reason: 'left the start page');
  });

  testWidgets('hero keeps decorative tiles when services fail to load', (tester) async {
    final backend = FakeBackend()..failServicesTimes = 1;
    await pumpBrovialApp(tester, backend: backend, size: desktopSize);
    expect(find.byKey(const ValueKey('hero-service-1')), findsNothing);
    expect(find.byIcon(Icons.electrical_services_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['de', 'en']) {
    for (final width in [1024.0, 1200.0, 1360.0]) {
      for (final token in [null, 'token-customer', 'token-admin']) {
        testWidgets('app bar and hero fit: $language, ${width.toInt()} px, ${token ?? 'guest'}', (tester) async {
          await pumpBrovialApp(tester, size: Size(width, 800), storedToken: token, languageStorage: InMemoryLanguageStorage(language));
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('hero-service-9')), findsOneWidget);
          expect(
            find.byTooltip(language == 'de' ? 'Menü öffnen' : 'Open menu'),
            width < (token == 'token-customer' ? 1360 : 1200) ? findsOneWidget : findsNothing,
          );
        });
      }
    }
  }
}
