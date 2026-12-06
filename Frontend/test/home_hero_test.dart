import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:brovial/core/storage/language_storage.dart';
import 'package:brovial/core/widgets/brovial_card.dart';
import 'package:brovial/core/widgets/page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Finder roundedPanel(Color color) => find.byWidgetPredicate((widget) {
  if (widget is! DecoratedBox || widget.decoration is! BoxDecoration) return false;
  final decoration = widget.decoration as BoxDecoration;
  return decoration.color == color && decoration.borderRadius != null;
});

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
      expect(find.descendant(of: tile, matching: find.text(displayedServiceName(seededServiceNames[id - 1]))), findsOneWidget);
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

  testWidgets('desktop retains the original mosaic and stacks the two actions in the original palette', (tester) async {
    final action = find.byKey(const ValueKey('home-start-request'));
    final heroTile = find.byKey(const ValueKey('hero-service-1'));
    final catalogTile = find.byKey(const ValueKey('service-card-1'));
    await pumpBrovialApp(tester, size: desktopSize);
    expect(tester.getTopLeft(heroTile).dx, greaterThan(tester.getTopLeft(action).dx));
    expect(tester.getTopLeft(catalogTile).dy, greaterThan(tester.getBottomRight(heroTile).dy));
    expect(find.text('Alle Gewerke.\nEine App.', findRichText: true), findsOneWidget);
    const introBlack = Color(0xFF111111);
    final banner = find.text('Mehrere Gewerke? Eine Anfrage.');
    final blackPanel = find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == introBlack,
    );
    expect(find.ancestor(of: banner, matching: blackPanel), findsOneWidget);
    expect(find.ancestor(of: action, matching: blackPanel), findsOneWidget);
    for (final (label, icon) in [
      ('Anfrage stellen', Icons.edit_note_rounded),
      ('Angebot erhalten', Icons.request_quote_rounded),
      ('Termin buchen', Icons.event_available_rounded),
    ]) {
      final card = find.ancestor(of: find.text(label), matching: find.byType(BrovialCard));
      final symbol = find.descendant(of: card, matching: find.byIcon(icon));
      expect(tester.getCenter(symbol).dx, closeTo(tester.getCenter(card).dx, 0.01));
    }
    for (final number in ['01', '02', '03', '1', '2', '3']) {
      expect(find.text(number), findsNothing);
    }
    final inspection = find.byKey(const ValueKey('desktop-inspection-action'));
    expect(tester.getTopLeft(inspection).dy, greaterThan(tester.getBottomRight(action).dy));
    expect(tester.getSize(action).height, greaterThanOrEqualTo(78));
    expect(find.byKey(const ValueKey('hero-our-work')), findsNothing);
    expect(Theme.of(tester.element(action)).colorScheme.primary, const Color(0xFF111111));
    const actionGold = Color(0xFFE0A800);
    final desktopBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(desktopBar.backgroundColor, introBlack);
    expect(desktopBar.shape, const RoundedRectangleBorder());
    expect(
      find.ancestor(of: find.text("So funktioniert's"), matching: find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == const Color(0xFFEFEFEB),
      )),
      findsOneWidget,
    );
    Color? cardColor(Finder card) => tester.widget<Material>(
      find.descendant(of: card, matching: find.byType(Material)),
    ).color;
    expect(cardColor(action), actionGold);
    expect(cardColor(inspection), actionGold);
    final hours = find.text('Öffnungszeiten');
    expect(find.ancestor(of: hours, matching: roundedPanel(introBlack)), findsOneWidget);
    final imprint = find.byKey(const ValueKey('footer-imprint'));
    final privacy = find.byKey(const ValueKey('footer-privacy'));
    final legalSpacing = tester.getCenter(privacy).dy - tester.getCenter(imprint).dy;
    expect(legalSpacing, inInclusiveRange(24, 30));
    expect(find.text('Besichtigung buchen'), findsOneWidget);

    await pumpBrovialApp(tester, size: phoneSize);
    expect(heroTile, findsNothing);
    expect(cardColor(action), actionGold);
    expect(cardColor(find.byKey(const ValueKey('home-inspection-action'))), actionGold);
    expect(tester.widget<Text>(find.text('Kostenloses Angebot erhalten')).style?.color, introBlack);
    expect(tester.widget<Text>(find.text('Kostenloser Termin vor Ort')).style?.color, introBlack);
    final shell = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(shell.backgroundColor, introBlack);
    final servicesContent = find.byKey(const ValueKey('home-services-and-content'));
    expect(tester.widget<ColoredBox>(servicesContent).color,
        Theme.of(tester.element(servicesContent)).scaffoldBackgroundColor);
    final navigation = shell.bottomNavigationBar!;
    final navigationFinder = find.byWidget(navigation);
    expect(tester.getTopLeft(servicesContent).dy,
        greaterThanOrEqualTo(tester.getTopLeft(navigationFinder).dy));
    final navigationBackground = find.descendant(
      of: find.byWidget(navigation),
      matching: find.byType(ColoredBox),
    );
    expect(tester.widget<ColoredBox>(navigationBackground).color, introBlack);
    expect(find.byKey(const ValueKey('hero-our-work')), findsOneWidget);
    expect(tester.getTopLeft(catalogTile).dy, greaterThan(tester.getBottomRight(action).dy));
    expect(find.text('Öffnungszeiten'), findsNothing);
    expect(find.byKey(const ValueKey('footer-legal')), findsNothing);
    final steps = find.byKey(const ValueKey('home-steps-action'));
    expect(steps, findsOneWidget);
    expect(tester.getTopLeft(servicesContent).dy - tester.getBottomRight(steps).dy,
        greaterThanOrEqualTo(16));
    final phoneBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(phoneBar.backgroundColor, introBlack);
    expect(phoneBar.shape, const RoundedRectangleBorder());
    expect(find.ancestor(of: action, matching: blackPanel), findsOneWidget);
    expect(find.ancestor(of: steps, matching: blackPanel), findsOneWidget);
    expect(find.ancestor(of: banner, matching: blackPanel), findsOneWidget);
    final stepsStyle = tester.widget<FilledButton>(steps).style!;
    expect(stepsStyle.backgroundColor?.resolve({}), cardColor(find.byKey(const ValueKey('hero-our-work'))));
    expect(stepsStyle.side?.resolve({}), BorderSide.none);
    expect(find.descendant(of: steps, matching: find.byIcon(Icons.arrow_forward_rounded)), findsNWidgets(2));
    expect(find.text('Kostenlos & unverbindlich'), findsNothing);
    expect(find.descendant(of: steps, matching: find.text('In 3 Schritten zum Handwerker')), findsOneWidget);
    final circle = find.byWidgetPredicate(
      (widget) => widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );
    for (final number in ['1', '2', '3']) {
      final label = find.descendant(of: steps, matching: find.text(number));
      expect(label, findsOneWidget);
      expect(find.ancestor(of: label, matching: circle), findsOneWidget);
    }
    await tester.ensureVisible(steps);
    await tester.tap(steps);
    await tester.pumpAndSettle();
    expect(find.text('Welche Leistungen benötigen Sie?'), findsOneWidget);
  });

  testWidgets('pulling down at the top on iOS keeps the hero in place',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await pumpBrovialApp(tester, size: phoneSize);

    final heroAction = find.text('Kostenloses Angebot erhalten');
    final initialPosition = tester.getCenter(heroAction);
    final gesture = await tester.startGesture(initialPosition);
    await gesture.moveBy(const Offset(0, 130));
    await tester.pump();
    expect(tester.getCenter(heroAction), initialPosition);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('phone navigation stays visible on chat and profile',
      (tester) async {
    await pumpBrovialApp(tester, size: phoneSize, storedToken: 'token-customer');
    final navigation = find.byKey(const ValueKey('mobile-navigation'));

    for (final (label, path) in [('Chat', '/nachrichten'), ('Profil', '/konto'), ('Home', '/')]) {
      await tester.tap(find.descendant(of: navigation, matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(GoRouter.of(tester.element(navigation)).state.uri.path, path);
      for (final tab in ['Home', 'Aufträge', 'Anfrage', 'Chat', 'Profil']) {
        expect(find.descendant(of: navigation, matching: find.text(tab)), findsOneWidget);
      }
    }
  });

  testWidgets('phone services button opens the full catalog', (tester) async {
    await pumpBrovialApp(tester, size: phoneSize);
    final services = find.byKey(const ValueKey('home-services-action'));
    final tile = find.byKey(const ValueKey('service-card-1'));
    expect(find.descendant(of: services, matching: find.text('Leistungen')), findsOneWidget);
    expect(find.descendant(of: services, matching: find.byType(OutlinedButton)), findsOneWidget);
    expect(tester.getBottomRight(services).dy, lessThan(tester.getTopLeft(tile).dy));
    await tester.ensureVisible(services);
    await tester.tap(services);
    await tester.pumpAndSettle();
    expect(services, findsNothing);
    expect(tile, findsOneWidget);
    final card = find.descendant(of: tile, matching: find.byType(BrovialCard));
    expect(tester.widget<BrovialCard>(card).outlined, isTrue);
    const black = Color(0xFF111111);
    expect(tester.widget<AppBar>(find.byType(AppBar)).backgroundColor, black);
    final titleBackground = find.descendant(
      of: find.byType(PageHeader),
      matching: find.byWidgetPredicate(
        (widget) => widget is DecoratedBox &&
            widget.decoration == const BoxDecoration(color: black),
      ),
    );
    expect(titleBackground, findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(services, findsOneWidget);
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
