import 'package:brovial/core/l10n/app_localizations.dart';
import 'package:brovial/core/router/deferred_page.dart';
import 'package:brovial/core/theme/app_theme.dart';
import 'package:brovial/core/theme/page_transitions.dart';
import 'package:brovial/core/widgets/skeleton_loader.dart';
import 'package:brovial/features/catalog/services_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  test('the theme has no page animation on any platform', () {
    final theme = AppTheme.light().pageTransitionsTheme;
    for (final platform in TargetPlatform.values) {
      expect(theme.builders[platform], isA<InstantPageTransitionsBuilder>(), reason: '$platform');
    }
  });

  testWidgets('a page change is instant: the new page is fully there after one frame', (tester) async {
    await pumpBrovialApp(tester, size: desktopSize);
    await tester.tap(find.widgetWithText(TextButton, 'Leistungen').first);
    await tester.pump();

    expect(find.byType(ServicesPage), findsOneWidget);
    expect(find.text('In 3 Schritten zum Handwerker'), findsNothing, reason: 'the old page is gone at once');
    final animated = find.ancestor(of: find.byType(ServicesPage), matching: find.byWidgetPredicate((w) => w is FadeTransition || w is SlideTransition));
    for (final widget in tester.widgetList(animated)) {
      if (widget is FadeTransition) expect(widget.opacity.value, 1);
      if (widget is SlideTransition) expect(widget.position.value, Offset.zero);
    }
    expect(tester.takeException(), isNull);
  });

  test('the instant builder returns the page itself', () {
    const page = SizedBox();
    final built = const InstantPageTransitionsBuilder().buildTransitions(
      MaterialPageRoute<void>(builder: (_) => page),
      _FakeContext(),
      const AlwaysStoppedAnimation(0.5),
      kAlwaysDismissedAnimation,
      page,
    );
    expect(identical(built, page), isTrue);
  });

  group('lazy page groups', () {
    test('once loaded, a group is not loaded again', () async {
      var calls = 0;
      final group = DeferredLibrary(() async => calls++);
      expect(group.isLoaded, isFalse);
      await group.load();
      await group.load();
      expect(calls, 1);
      expect(group.isLoaded, isTrue);
    });

    test('after a failed download the next open tries again', () async {
      var calls = 0;
      final group = DeferredLibrary(() async {
        calls++;
        if (calls == 1) throw StateError('offline');
      });
      await expectLater(group.load(), throwsStateError);
      expect(group.isLoaded, isFalse);
      await group.load();
      expect(calls, 2);
      expect(group.isLoaded, isTrue);
    });

    testWidgets('skeleton while loading, then the page; retry after an error', (tester) async {
      var fail = true;
      final group = DeferredLibrary(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        if (fail) throw StateError('offline');
      });
      await pumpLocalized(tester, DeferredPage(library: group, builder: (_) => const Text('Seite geladen')));
      expect(find.byType(SkeletonLoader), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Die Seite konnte nicht geladen werden.'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Erneut versuchen'));
      await tester.pump();
      expect(find.byType(SkeletonLoader), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Seite geladen'), findsOneWidget);
    });
  });
}

class _FakeContext extends Fake implements BuildContext {}

Future<void> pumpLocalized(WidgetTester tester, Widget child) {
  return tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('de'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  ));
}
