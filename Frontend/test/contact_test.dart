import 'package:brovial/core/company_info.dart';
import 'package:brovial/core/storage/language_storage.dart';
import 'package:brovial/core/widgets/app_footer.dart';
import 'package:brovial/core/widgets/brovial_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

final section = find.byKey(const ValueKey('contact-section'));
Finder inSection(String text) => find.descendant(of: section, matching: find.text(text));

void main() {
  testWidgets('BV mark and Brovial Handwerk wordmark in the app bar', (tester) async {
    await pumpBrovialApp(tester, size: phoneSize);
    final logos = tester.widgetList<Image>(find.descendant(of: find.byType(BrovialLogo), matching: find.byType(Image)));
    expect(logos, isNotEmpty);
    for (final image in logos) {
      expect((image.image as AssetImage).assetName, BrovialLogo.markAsset);
      expect(image.color, isNull, reason: 'the original white and gold are retained');
    }
    expect(find.text('Brovial'), findsOneWidget);
    expect(tester.widget<BrovialLogo>(find.byType(BrovialLogo).first).size, 26);
    final handwerk = find.descendant(of: find.byType(AppBar), matching: find.text('HANDWERK'));
    expect(tester.widget<Text>(handwerk).style?.fontSize, greaterThan(8));
    expect(tester.widget<Text>(handwerk).style?.color, const Color(0xFFE0A800));

    await pumpBrovialApp(tester, size: desktopSize);
    final desktopLogo = tester.widget<Image>(find.descendant(
      of: find.byType(BrovialLogo),
      matching: find.byType(Image),
    ));
    expect((desktopLogo.image as AssetImage).assetName, BrovialLogo.markAsset);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the logo and badge files are bundled', (tester) async {
    for (final asset in [BrovialLogo.markAsset, CompanyInfo.check24BadgeAsset]) {
      final data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(1000), reason: asset);
    }
  });

  testWidgets('contact page: phone, location and email work', (tester) async {
    final app = await pumpBrovialApp(tester, size: phoneSize, initialLocation: '/kontakt');
    await tester.ensureVisible(section);
    await tester.pumpAndSettle();
    expect(inSection('Kontaktieren Sie uns'), findsOneWidget);
    expect(find.descendant(of: section, matching: find.textContaining('Partner für Innenausbau und Renovierungen')), findsOneWidget);
    expect(inSection('+49 1520 8276840'), findsOneWidget);
    expect(inSection('Westbahnhof 5, 38118 Braunschweig'), findsOneWidget);
    expect(inSection('info@brovial.de'), findsOneWidget);

    await tapVisible(tester, find.byKey(const ValueKey('contact-phone')));
    await tapVisible(tester, find.byKey(const ValueKey('contact-email')));
    await tapVisible(tester, find.byKey(const ValueKey('contact-location')));
    expect(app.links.opened[0].toString(), 'tel:+4915208276840');
    expect(app.links.opened[1].toString(), 'mailto:info@brovial.de');
    expect(app.links.opened[2].host, 'www.google.com');
    expect(app.links.opened[2].queryParameters['query'], 'Brovial GmbH, Westbahnhof 5, 38118 Braunschweig');
    expect(tester.takeException(), isNull);
  });

  testWidgets('no mail app: the address is copied instead', (tester) async {
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));

    final links = RecordingLinks()..canOpen = false;
    await pumpBrovialApp(tester, initialLocation: '/kontakt', links: links);
    await tapVisible(tester, find.byKey(const ValueKey('contact-email')));
    expect(clipboard, 'info@brovial.de');
    expect(find.text('In die Zwischenablage kopiert: info@brovial.de'), findsOneWidget);
  });

  testWidgets('desktop: „Kontakt“ in the app bar opens /kontakt', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize);
    await tester.tap(find.widgetWithText(TextButton, 'Kontakt').first);
    await tester.pumpAndSettle();
    expect(find.text('Kontaktieren Sie uns'), findsWidgets);
    expect(find.text('In 3 Schritten zum Handwerker'), findsNothing, reason: 'left the start page');
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone: „Kontakt“ in the menu; English texts', (tester) async {
    await pumpBrovialApp(tester, size: phoneSize, languageStorage: InMemoryLanguageStorage('en'));
    await tester.tap(find.byTooltip('Open menu'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(ListTile, 'Contact'));
    expect(inSection('Contact us'), findsOneWidget);
    expect(inSection('Phone'), findsOneWidget);
    expect(inSection('Location'), findsOneWidget);
    expect(inSection('Email'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('footer: Impressum, Datenschutz, AGB open the in-app legal pages', (tester) async {
    final app = await pumpBrovialApp(tester, size: desktopSize);
    final pages = {
      'Impressum': ('legal-imprint', 'Angaben gemäß § 5 DDG'),
      'Datenschutz': ('legal-privacy', 'Datenschutzerklärung'),
      'Allgemeine Geschäftsbedingungen': ('legal-terms', 'Terms and Conditions'),
    };
    for (final MapEntry(key: label, value: (pageKey, heading)) in pages.entries) {
      final legal = find.byKey(const ValueKey('footer-legal'));
      await tester.ensureVisible(legal);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: legal, matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey(pageKey)), findsOneWidget);
      expect(find.text(heading), findsOneWidget);
    }
    expect(app.links.opened, isEmpty, reason: 'the legal pages are part of the app now');
  });

  testWidgets('phone contact footer has the three legal links', (tester) async {
    await pumpBrovialApp(tester, size: phoneSize, initialLocation: '/kontakt');
    final footer = find.byType(AppFooter);
    await tester.ensureVisible(find.byKey(const ValueKey('footer-legal')));
    final links = find.descendant(of: footer, matching: find.byType(TextButton));
    expect(links, findsNWidgets(3));
    for (final name in ['Impressum', 'Datenschutz', 'Allgemeine Geschäftsbedingungen']) {
      expect(find.descendant(of: footer, matching: find.text(name)), findsOneWidget);
    }
    await tapVisible(tester, find.byKey(const ValueKey('footer-imprint')));
    expect(find.byKey(const ValueKey('legal-imprint')), findsOneWidget);
    expect(find.byKey(const ValueKey('footer-legal')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop contact and references omit the legal footer', (tester) async {
    for (final route in ['/kontakt', '/referenzen']) {
      await pumpBrovialApp(tester, size: desktopSize, initialLocation: route);
      expect(find.byKey(const ValueKey('footer-legal')), findsNothing);
    }
  });
}
