import 'package:brovial/core/storage/theme_storage.dart';
import 'package:brovial/core/theme/app_colors.dart';
import 'package:brovial/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  group('Appearance', () {
    testWidgets('account page switches light / dark and remembers the choice', (tester) async {
      final storage = InMemoryThemeStorage();
      final theme = ThemeModeProvider(storage);
      await pumpBrovialApp(tester, initialLocation: '/konto', storedToken: 'token-customer', themeProvider: theme);

      final appearance = find.byKey(const ValueKey('theme-mode'));
      await tester.ensureVisible(appearance);
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(appearance)).brightness, Brightness.light);

      await tester.tap(find.text('Dunkel'));
      await tester.pumpAndSettle();
      expect(theme.mode, ThemeMode.dark);
      expect(storage.value, 'dark');
      expect(Theme.of(tester.element(appearance)).brightness, Brightness.dark);
      expect(Theme.of(tester.element(appearance)).extension<BrovialPalette>(), BrovialPalette.dark);

      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();
      expect(theme.mode, ThemeMode.system);
      expect(storage.value, 'system');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a stored choice is restored at start', (tester) async {
      final theme = ThemeModeProvider(InMemoryThemeStorage('dark'));
      await theme.restore();
      await pumpBrovialApp(tester, themeProvider: theme);
      expect(Theme.of(tester.element(find.byKey(const ValueKey('home-trust')))).brightness, Brightness.dark);
    });
  });

  group('Start page', () {
    for (final dark in [false, true]) {
      for (final size in [phoneSize, desktopSize]) {
        testWidgets('${dark ? 'dark' : 'light'}, ${size.width.toInt()} px: all sections, no overflow', (tester) async {
          final theme = ThemeModeProvider(InMemoryThemeStorage(dark ? 'dark' : 'light'));
          await theme.restore();
          await pumpBrovialApp(tester, size: size, themeProvider: theme);
          expect(find.text(size == desktopSize ? "So funktioniert's" : 'In 3 Schritten zum Handwerker'), findsOneWidget);
          expect(find.text('Besichtigung buchen'), findsOneWidget);
          expect(find.byKey(const ValueKey('home-trust')), findsOneWidget);
          expect(find.text('Angebot vor Arbeitsbeginn'), findsOneWidget);
          expect(find.byKey(const ValueKey('service-card-1')), findsOneWidget);
          final footer = find.byKey(const ValueKey('footer-legal'));
          if (size == desktopSize) {
            await tester.scrollUntilVisible(footer, 400, scrollable: find.byType(Scrollable).first);
          } else {
            expect(footer, findsNothing);
          }
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('home shows all three actions before the steps and catalog', (tester) async {
      await pumpBrovialApp(tester, size: phoneSize);
      final request = find.byKey(const ValueKey('home-start-request'));
      final inspection = find.text('Besichtigung buchen');
      final references = find.byKey(const ValueKey('hero-our-work'));
      final steps = find.text('In 3 Schritten zum Handwerker');
      final catalog = find.byKey(const ValueKey('service-card-1'));
      final top = [request, inspection, references, steps, catalog]
          .map((item) => tester.getTopLeft(item).dy).toList();
      expect(top, orderedEquals([...top]..sort()));
      await tester.ensureVisible(inspection);
      await tester.tap(inspection);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('guest-inspection-submit')), findsOneWidget);
    });

    testWidgets('black trade icons have gold tiles and trust labels share one action', (tester) async {
      await pumpBrovialApp(tester, size: phoneSize);
      final tradeIcon = find.descendant(
        of: find.byKey(const ValueKey('service-card-1')),
        matching: find.byType(Icon),
      );
      expect(tester.widget<Icon>(tradeIcon).color, const Color(0xFF111111));
      final tile = find.ancestor(of: tradeIcon, matching: find.byWidgetPredicate(
        (widget) => widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == const Color(0xFFE0A800),
      ));
      expect(tile, findsOneWidget);
      final action = find.byKey(const ValueKey('home-trust-action'));
      for (final label in ['Verlässlich', 'Professionell', 'Regional']) {
        expect(find.descendant(of: action, matching: find.text(label)), findsOneWidget);
      }
      expect(
        tester.widget<Text>(find.descendant(of: action, matching: find.text('Professionell'))).style?.fontSize,
        lessThan(tester.widget<Text>(find.descendant(of: action, matching: find.text('Regional'))).style!.fontSize!),
      );
      await tester.ensureVisible(action);
      final details = find.byKey(const ValueKey('home-trust'));
      final beforeTap = tester.getTopLeft(details).dy;
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(details).dy, lessThan(beforeTap));
    });

    testWidgets('text scaled to 200 % still fits on a phone', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpBrovialApp(tester, size: phoneSize);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('home-trust')), 400, scrollable: find.byType(Scrollable).first);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('login: brand panel beside the form on desktop, form only on phones', (tester) async {
    await pumpBrovialApp(tester, initialLocation: '/login');
    expect(find.text('Alle Gewerke. Eine App.'), findsOneWidget);
    await pumpBrovialApp(tester, initialLocation: '/login', size: phoneSize);
    expect(find.text('Alle Gewerke. Eine App.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
