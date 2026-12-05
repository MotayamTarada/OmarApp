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
          expect(find.text("So funktioniert's"), findsOneWidget);
          expect(find.text('Unsere Leistungen'), findsOneWidget);
          expect(find.byKey(const ValueKey('home-trust')), findsOneWidget);
          expect(find.text('Angebot vor Arbeitsbeginn'), findsOneWidget);
          expect(find.text('Jetzt anfragen'), findsWidgets, reason: 'service cards');
          await tester.scrollUntilVisible(find.byKey(const ValueKey('footer-check24')), 400, scrollable: find.byType(Scrollable).first);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('hero has a single primary button', (tester) async {
      await pumpBrovialApp(tester, size: phoneSize);
      final hero = find.ancestor(of: find.byKey(const ValueKey('hero-our-work')), matching: find.byType(Wrap)).first;
      expect(find.descendant(of: hero, matching: find.byType(FilledButton)), findsOneWidget);
      expect(find.descendant(of: hero, matching: find.byType(OutlinedButton)), findsNothing);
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
