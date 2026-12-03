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
  testWidgets('Brovial GmbH logo in the app bar (dark version) and footer', (tester) async {
    await pumpBrovialApp(tester);
    final logos = tester.widgetList<Image>(find.descendant(of: find.byType(BrovialLogo), matching: find.byType(Image)));
    expect(logos, isNotEmpty);
    for (final image in logos) {
      expect((image.image as AssetImage).assetName, BrovialLogo.assetOnDark);
    }
    expect(find.text('BROVIAL'), findsNothing, reason: 'the old text logo is gone');
    final inBar = find.descendant(of: find.byType(AppBar), matching: find.byType(BrovialLogo));
    expect(tester.getSize(inBar).height, closeTo(48, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the logo and badge files are bundled', (tester) async {
    for (final asset in [BrovialLogo.assetOnDark, BrovialLogo.assetOnLight, CompanyInfo.check24BadgeAsset]) {
      final data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(10000), reason: asset);
    }
  });

  testWidgets('start page: „Kontaktieren Sie uns“ with phone, location, email', (tester) async {
    final app = await pumpBrovialApp(tester, size: phoneSize);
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
    expect(find.text("So funktioniert's"), findsNothing, reason: 'left the start page');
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

  testWidgets('footer: Brovial GmbH with address, phone, email', (tester) async {
    await pumpBrovialApp(tester, initialLocation: '/kontakt');
    final footer = find.byKey(const ValueKey('footer-contact'));
    await tester.ensureVisible(footer);
    expect(find.descendant(of: footer, matching: find.text('Brovial GmbH')), findsOneWidget);
    expect(find.descendant(of: footer, matching: find.text('Telefon: +49 1520 8276840')), findsOneWidget);
    expect(find.descendant(of: footer, matching: find.text('E-Mail: info@brovial.de')), findsOneWidget);
    expect(find.textContaining('Brovial GmbH · Alle Gewerke.'), findsOneWidget);
  });

  testWidgets('footer: CHECK24 Profi badge opens the CHECK24 profile', (tester) async {
    final app = await pumpBrovialApp(tester, size: phoneSize);
    final badge = find.byKey(const ValueKey('footer-check24'));
    await tapVisible(tester, badge);
    expect(app.links.opened.single.toString(), 'https://handwerk.check24.de/craftsmen/cs/profile/sp_kOBQK');
    expect(find.bySemanticsLabel('CHECK24-Profil von Brovial öffnen (Profi seit 2025)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('footer: Impressum, Datenschutz, AGB open the in-app legal pages', (tester) async {
    final app = await pumpBrovialApp(tester, size: desktopSize, initialLocation: '/kontakt');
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

  testWidgets('footer: „Entwickelt von Motix Technologies“ opens the developer site', (tester) async {
    final app = await pumpBrovialApp(tester, size: phoneSize, initialLocation: '/kontakt');
    final credit = find.byKey(const ValueKey('footer-developer'));
    await tapVisible(tester, credit);
    expect(find.text('Entwickelt von '), findsOneWidget);
    expect(find.bySemanticsLabel('Website von Motix Technologies öffnen'), findsOneWidget);
    expect(app.links.opened.single.toString(), 'https://motixtech.netlify.app/');
    expect(tester.takeException(), isNull);
  });

  testWidgets('footer: English „Developed by“', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize, initialLocation: '/kontakt', languageStorage: InMemoryLanguageStorage('en'));
    await tester.ensureVisible(find.byKey(const ValueKey('footer-developer')));
    await tester.pumpAndSettle();
    expect(find.text('Developed by '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('footer: contact block on the left, legal links before the CHECK24 badge on the right', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize, initialLocation: '/kontakt');
    final badge = find.byKey(const ValueKey('footer-check24'));
    await tester.ensureVisible(badge);
    await tester.pumpAndSettle();
    final logo = tester.getTopLeft(find.descendant(of: find.byType(AppFooter), matching: find.byType(BrovialLogo)));
    final contactTitle = tester.getTopLeft(find.text('Kontaktieren Sie uns').first);
    expect(logo.dx, closeTo(contactTitle.dx, 2), reason: 'footer starts at the same left edge as the page content');
    final legal = tester.getRect(find.byKey(const ValueKey('footer-legal')));
    final badgeRect = tester.getRect(badge);
    expect(legal.right, lessThan(badgeRect.left), reason: 'links come before the badge');
    // Test fonts are much wider than real ones, so the footer may wrap here;
    // links and badge always stay together on one row.
    expect((legal.center.dy - badgeRect.center.dy).abs(), lessThan(10));
    expect(tester.takeException(), isNull);
  });

  testWidgets('footer: phone layout without overflow', (tester) async {
    await pumpBrovialApp(tester, size: phoneSize, initialLocation: '/kontakt');
    await tester.ensureVisible(find.byKey(const ValueKey('footer-check24')));
    await tester.pumpAndSettle();
    expect(find.text('Impressum'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('footer: desktop shows logo, contact and badge without overflow', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize, initialLocation: '/kontakt');
    final badge = find.byKey(const ValueKey('footer-check24'));
    await tester.ensureVisible(badge);
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.descendant(of: badge, matching: find.byType(Image)));
    expect((image.image as AssetImage).assetName, CompanyInfo.check24BadgeAsset);
    expect(tester.takeException(), isNull);
  });
}
