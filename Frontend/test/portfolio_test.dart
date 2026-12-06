import 'package:brovial/core/storage/language_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void noLayoutErrors(WidgetTester tester, String where) => expect(tester.takeException(), isNull, reason: 'layout error at: $where');

FakeBackend withProjects() => FakeBackend()
  ..seedProject()
  ..seedProject(title: 'Trockenbauwand im Büro', serviceId: 6, images: 1, city: 'Potsdam')
  ..seedProject(title: 'Geheimer Entwurf', published: false);

void main() {
  group('Public portfolio', () {
    testWidgets('home page shows published references only', (tester) async {
      final backend = withProjects();
      await pumpBrovialApp(tester, backend: backend);
      await tester.ensureVisible(find.byKey(const ValueKey('home-references')));
      await tester.pumpAndSettle();
      expect(find.text('Aus unserer Arbeit'), findsOneWidget);
      expect(find.text('Bad komplett saniert'), findsOneWidget);
      expect(find.text('Trockenbauwand im Büro'), findsOneWidget);
      expect(find.text('Geheimer Entwurf'), findsNothing);
      expect(backend.imageRequests.every((r) => r.endsWith('?size=thumb')), isTrue, reason: 'cards load previews');
    });

    testWidgets('home page section is hidden without references', (tester) async {
      await pumpBrovialApp(tester);
      expect(find.byKey(const ValueKey('home-references')), findsNothing);
    });

    for (final (label, size) in [('phone', phoneSize), ('tablet', tabletSize), ('desktop', desktopSize)]) {
      testWidgets('list with service filter ($label)', (tester) async {
        await pumpBrovialApp(tester, backend: withProjects(), initialLocation: '/referenzen', size: size);
        expect(find.text('Unsere Arbeiten'), findsOneWidget);
        expect(find.byKey(const ValueKey('reference-1')), findsOneWidget);
        expect(find.byKey(const ValueKey('reference-2')), findsOneWidget);
        expect(find.byKey(const ValueKey('reference-3')), findsNothing, reason: 'drafts are not public');
        expect(find.text('Badsanierung und Sanitär · Berlin · Mai 2026'), findsOneWidget);
        noLayoutErrors(tester, 'references $label');

        await tapVisible(tester, find.byKey(const ValueKey('ref-filter-6')));
        expect(find.byKey(const ValueKey('reference-1')), findsNothing);
        expect(find.byKey(const ValueKey('reference-2')), findsOneWidget);
        await tapVisible(tester, find.byKey(const ValueKey('ref-filter-all')));
        expect(find.byKey(const ValueKey('reference-1')), findsOneWidget);
      });
    }

    testWidgets('detail: gallery, caption, enlarge, request a similar job', (tester) async {
      final backend = withProjects();
      await pumpBrovialApp(tester, backend: backend, initialLocation: '/referenzen', size: phoneSize, storedToken: 'token-customer');
      await tapVisible(tester, find.byKey(const ValueKey('reference-1')));

      expect(find.text('Fliesen bis zur Decke, neue Dusche.'), findsOneWidget);
      expect(find.text('Foto 1 von 2'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('ref-caption'))).data, 'Vorher');
      expect(backend.imageRequests, contains('/projects/1/images/101'), reason: 'the large photo is the full size');
      expect(tester.widget<IconButton>(find.byKey(const ValueKey('ref-prev'))).onPressed, isNull);

      await tapVisible(tester, find.byKey(const ValueKey('ref-next')));
      expect(find.text('Foto 2 von 2'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('ref-caption'))).data, '');
      await tapVisible(tester, find.byKey(const ValueKey('ref-thumb-0')));
      expect(find.text('Foto 1 von 2'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('ref-photo')));
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ref-close')));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
      noLayoutErrors(tester, 'reference detail phone');

      await tapVisible(tester, find.byKey(const ValueKey('ref-request')));
      expect(find.byKey(const ValueKey('request-form-header')), findsOneWidget);
    });

    testWidgets('draft references are not reachable', (tester) async {
      await pumpBrovialApp(tester, backend: withProjects(), initialLocation: '/referenzen/3');
      expect(find.text('Geheimer Entwurf'), findsNothing);
      expect(find.text('Seite nicht gefunden'), findsOneWidget);
    });

    testWidgets('English', (tester) async {
      await pumpBrovialApp(tester, backend: withProjects(), initialLocation: '/referenzen/1', size: phoneSize, languageStorage: InMemoryLanguageStorage('en'));
      expect(find.text('Photo 1 of 2'), findsOneWidget);
      expect(find.text('Request a similar job'), findsOneWidget);
      noLayoutErrors(tester, 'reference detail en');
    });
  });

  group('Admin portfolio', () {
    Future<TestApp> openAdmin(WidgetTester tester, String path, FakeBackend backend, {Size size = desktopSize}) =>
        pumpBrovialApp(tester, backend: backend, initialLocation: path, storedToken: 'token-admin', size: size);

    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('list shows drafts and published references ($label)', (tester) async {
        final backend = withProjects();
        await openAdmin(tester, '/admin/referenzen', backend, size: size);
        expect(find.byKey(const ValueKey('admin-project-3')), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('admin-project-3')), matching: find.text('Entwurf')), findsOneWidget);
        expect(find.descendant(of: find.byKey(const ValueKey('admin-project-1')), matching: find.text('Veröffentlicht')), findsOneWidget);
        noLayoutErrors(tester, 'admin references $label');

        await tapVisible(tester, find.byKey(const ValueKey('project-3-up')));
        expect(backend.projectCalls.single.body, {
          'ids': [1, 3, 2],
        });
      });
    }

    testWidgets('create, upload photos, publish', (tester) async {
      final backend = FakeBackend();
      final picker = FakeMediaPicker();
      await pumpBrovialApp(tester, backend: backend, picker: picker, initialLocation: '/admin/referenzen/neu', storedToken: 'token-admin');

      await tapVisible(tester, find.byKey(const ValueKey('project-save')));
      expect(find.text('Dieses Feld ist ein Pflichtfeld.'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('project-title')), 'Fassade streichen');
      await tapVisible(tester, find.byKey(const ValueKey('project-save')));
      expect(find.text('Malerarbeiten und Streichen bietet BROVIAL nicht an.'), findsWidgets);
      expect(backend.projectCalls, isEmpty);

      await tester.enterText(find.byKey(const ValueKey('project-title')), 'Badsanierung Altbau');
      await tester.enterText(find.byKey(const ValueKey('project-city')), 'Berlin');
      await tester.enterText(find.byKey(const ValueKey('project-description')), 'Fliesen und Dusche neu.');
      await tapVisible(tester, find.byKey(const ValueKey('project-save')));
      expect(backend.projectCalls.single.body, {
        'title': 'Badsanierung Altbau',
        'description': 'Fliesen und Dusche neu.',
        'service_id': null,
        'city': 'Berlin',
        'completed_on': null,
      });
      expect(find.text('Referenz angelegt. Jetzt Fotos hinzufügen.'), findsOneWidget);
      expect(find.text('Noch keine Fotos.'), findsOneWidget);
      expect(find.byKey(const ValueKey('project-need-photo')), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const ValueKey('project-publish'))).onPressed, isNull);

      picker.nextPick = [
        FakeMediaPicker.file('baustelle.jpg', size: 2 * 1024 * 1024),
        FakeMediaPicker.file('animation.gif', size: 1000),
        FakeMediaPicker.file('riesig.png', size: 12 * 1024 * 1024),
      ];
      await tapVisible(tester, find.byKey(const ValueKey('project-add-photos')));
      expect(backend.projectUploads, ['baustelle.jpg']);
      expect(find.textContaining('„animation.gif“ ist kein JPG, PNG oder WebP.'), findsOneWidget);
      expect(find.textContaining('„riesig.png“ ist zu groß (maximal 10 MB).'), findsOneWidget);
      expect(find.text('1 Foto hochgeladen.'), findsOneWidget);
      expect(find.text('Titelbild'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('project-publish')));
      expect(backend.projectCalls.last.path, '/admin/projects/1/publish');
      expect(find.text('Öffentlich sichtbar auf der Seite „Unsere Arbeiten“.'), findsOneWidget);
      expect(find.byKey(const ValueKey('project-unpublish')), findsOneWidget);
    });

    testWidgets('captions, photo order, delete photo and project', (tester) async {
      final backend = withProjects();
      await openAdmin(tester, '/admin/referenzen/1', backend, size: tabletSize);
      noLayoutErrors(tester, 'admin reference tablet');

      await tapVisible(tester, find.byKey(const ValueKey('photo-102-caption')));
      await tester.enterText(find.byKey(const ValueKey('photo-caption')), 'Wand streichen');
      await tester.tap(find.byKey(const ValueKey('photo-caption-save')));
      await tester.pumpAndSettle();
      expect(find.text('Malerarbeiten und Streichen bietet BROVIAL nicht an.'), findsOneWidget, reason: 'checked before sending');
      await tester.enterText(find.byKey(const ValueKey('photo-caption')), 'Nachher');
      await tester.tap(find.byKey(const ValueKey('photo-caption-save')));
      await tester.pumpAndSettle();
      expect(backend.projectCalls.last.body, {'caption': 'Nachher'});
      expect(find.text('Nachher'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('photo-101-back')));
      expect(backend.projectCalls.last.body, {
        'ids': [102, 101],
      });

      await tapVisible(tester, find.byKey(const ValueKey('photo-101-delete')));
      await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
      await tester.pumpAndSettle();
      expect(backend.projectCalls.last.method, 'DELETE');
      expect(find.byKey(const ValueKey('project-photo-101')), findsNothing);

      await tapVisible(tester, find.byKey(const ValueKey('project-delete')));
      expect(find.text('„Bad komplett saniert“ wird mit allen Fotos endgültig gelöscht.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
      await tester.pumpAndSettle();
      expect(find.text('Referenz gelöscht.'), findsOneWidget);
      expect(find.byKey(const ValueKey('admin-project-1')), findsNothing);
      expect(find.byKey(const ValueKey('admin-project-2')), findsOneWidget);
    });
  });
}
