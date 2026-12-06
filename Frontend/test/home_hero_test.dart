import 'package:brovial/core/storage/language_storage.dart';
import 'package:brovial/core/widgets/brovial_card.dart';
import 'package:brovial/core/widgets/page_header.dart';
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

  testWidgets('desktop retains the original mosaic and stacks the two actions in the original palette', (tester) async {
    final action = find.byKey(const ValueKey('home-start-request'));
    final heroTile = find.byKey(const ValueKey('hero-service-1'));
    final catalogTile = find.byKey(const ValueKey('service-card-1'));
    await pumpBrovialApp(tester, size: desktopSize);
    expect(tester.getTopLeft(heroTile).dx, greaterThan(tester.getTopLeft(action).dx));
    expect(tester.getTopLeft(catalogTile).dy, greaterThan(tester.getBottomRight(heroTile).dy));
    expect(find.text('Alle Gewerke.\nEine App.', findRichText: true), findsOneWidget);
    final banner = find.text('Mehrere Gewerke? Eine Anfrage.');
    expect(find.ancestor(of: banner, matching: find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == const Color(0xFF111111),
    )), findsOneWidget);
    final inspection = find.byKey(const ValueKey('desktop-inspection-action'));
    expect(tester.getTopLeft(inspection).dy, greaterThan(tester.getBottomRight(action).dy));
    expect(tester.getSize(action).height, greaterThanOrEqualTo(78));
    expect(find.byKey(const ValueKey('hero-our-work')), findsNothing);
    expect(Theme.of(tester.element(action)).colorScheme.primary, const Color(0xFF111111));
    const introBlack = Color(0xFF111111);
    const actionYellow = Color(0xFFF9D86F);
    expect(tester.widget<AppBar>(find.byType(AppBar)).backgroundColor, introBlack);
    expect(
      find.ancestor(of: find.text("So funktioniert's"), matching: find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == const Color(0xFFEFEFEB),
      )),
      findsOneWidget,
    );
    Color? cardColor(Finder card) => tester.widget<Material>(
      find.descendant(of: card, matching: find.byType(Material)),
    ).color;
    expect(cardColor(action), actionYellow);
    expect(cardColor(inspection), actionYellow);
    final hours = find.text('Öffnungszeiten');
    expect(find.ancestor(of: hours, matching: find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == introBlack,
    )), findsOneWidget);
    final imprint = find.byKey(const ValueKey('footer-imprint'));
    final privacy = find.byKey(const ValueKey('footer-privacy'));
    final legalSpacing = tester.getCenter(privacy).dy - tester.getCenter(imprint).dy;
    expect(legalSpacing, inInclusiveRange(24, 30));
    expect(find.text('Besichtigung buchen'), findsOneWidget);

    await pumpBrovialApp(tester, size: phoneSize);
    expect(heroTile, findsNothing);
    const mobileGold = Color(0xFFE0A800);
    expect(cardColor(action), mobileGold);
    expect(cardColor(find.byKey(const ValueKey('home-inspection-action'))), mobileGold);
    expect(find.byKey(const ValueKey('hero-our-work')), findsOneWidget);
    expect(tester.getTopLeft(catalogTile).dy, greaterThan(tester.getBottomRight(action).dy));
    expect(find.text('Öffnungszeiten'), findsNothing);
    expect(find.byKey(const ValueKey('footer-legal')), findsNothing);
    final steps = find.byKey(const ValueKey('home-steps-action'));
    expect(steps, findsOneWidget);
    expect(tester.widget<AppBar>(find.byType(AppBar)).backgroundColor, introBlack);
    final introBackground = find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == introBlack,
    );
    expect(find.ancestor(of: action, matching: introBackground), findsOneWidget);
    expect(find.ancestor(of: steps, matching: introBackground), findsOneWidget);
    final stepsStyle = tester.widget<OutlinedButton>(steps).style!;
    expect(stepsStyle.backgroundColor?.resolve({}), Colors.transparent);
    expect(stepsStyle.side?.resolve({})?.color, mobileGold);
    expect(find.descendant(of: steps, matching: find.byIcon(Icons.arrow_forward_rounded)), findsNWidgets(2));
    expect(find.text('Kostenlos & unverbindlich'), findsNothing);
    for (final label in ['In 3 Schritten zum Handwerker', '01', '02', '03']) {
      expect(find.descendant(of: steps, matching: find.text(label)), findsOneWidget);
    }
    await tester.ensureVisible(steps);
    await tester.tap(steps);
    await tester.pumpAndSettle();
    expect(find.text('Schritt 1 von 3 · Leistungen'), findsOneWidget);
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
      matching: find.byWidgetPredicate((widget) => widget is ColoredBox && widget.color == black),
    );
    expect(titleBackground, findsOneWidget);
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
