import 'package:brovial/features/home/home_page.dart';
import 'package:brovial/models/admin_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> pick(WidgetTester tester, String key, String label) async {
  await tapVisible(tester, find.byKey(ValueKey(key)));
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  final f = find.byKey(ValueKey(key));
  await tester.ensureVisible(f);
  await tester.enterText(f, text);
  await tester.pumpAndSettle();
}

void noLayoutErrors(WidgetTester tester, String where) =>
    expect(tester.takeException(), isNull, reason: 'layout error at: $where');

Future<TestApp> openAdmin(WidgetTester tester, String path, FakeBackend backend, {Size size = desktopSize}) =>
    pumpBrovialApp(tester, backend: backend, initialLocation: path, storedToken: 'token-admin', size: size);

const painting = 'Malerarbeiten und Streichen bietet BROVIAL nicht an.';

void expectCall(({String method, String path, Map<String, dynamic> body}) call, String method, String path, [Map<String, dynamic>? body]) {
  expect(call.method, method);
  expect(call.path, path);
  if (body != null) expect(call.body, body);
}

void main() {
  group('Catalog helpers', () {
    test('painting check and reordering', () {
      expect(mentionsPainting('Malerarbeiten'), isTrue);
      expect(mentionsPainting('Fassade STREICHEN'), isTrue);
      expect(mentionsPainting('Anstreicher'), isTrue);
      expect(mentionsPainting('Streudienst im Winter'), isFalse);
      expect(movedIds([1, 2, 3], 1, -1), [2, 1, 3]);
      expect(movedIds([1, 2, 3], 2, 1), [1, 2, 3]);
    });
  });

  group('Services', () {
    for (final (label, size) in [('phone', phoneSize), ('tablet', tabletSize), ('desktop', desktopSize)]) {
      testWidgets('list with usage counts, inactive marker and painting note ($label)', (tester) async {
        await openAdmin(tester, '/admin/leistungen', FakeBackend(), size: size);
        expect(find.text(painting.replaceFirst('.', '. Diese Begriffe lehnt auch die Datenbank ab.')), findsOneWidget);
        expect(find.text('2 Fragen · in 3 Anfragen'), findsOneWidget);
        expect(find.text('Keine Fragen · noch nicht angefragt'), findsNWidgets(2));
        expect(find.descendant(of: find.byKey(const ValueKey('catalog-service-3')), matching: find.text('Deaktiviert')), findsOneWidget);
        expect(tester.widget<IconButton>(find.byKey(const ValueKey('service-1-up'))).onPressed, isNull);
        noLayoutErrors(tester, 'services $label');
      });
    }

    testWidgets('reorder with up / down', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen', backend);
      await tapVisible(tester, find.byKey(const ValueKey('service-2-up')));
      expectCall(backend.catalogCalls.single, 'PUT', '/admin/services/order', {'ids': [2, 1, 3]});
      expect(find.text('Reihenfolge gespeichert.'), findsOneWidget);
      expect(tester.getTopLeft(find.byKey(const ValueKey('catalog-service-2'))).dy, lessThan(tester.getTopLeft(find.byKey(const ValueKey('catalog-service-1'))).dy));
    });

    testWidgets('new service: painting refused, then created inactive or visible', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen', backend, size: phoneSize);
      await tapVisible(tester, find.byKey(const ValueKey('service-new')));

      await enter(tester, 'service-name', 'Malerarbeiten');
      await enter(tester, 'service-description', 'Wir streichen auch.');
      await tapVisible(tester, find.byKey(const ValueKey('service-save')));
      expect(backend.catalogCalls, isEmpty);
      expect(find.text(painting), findsNWidgets(3), reason: 'banner + name + description');

      await enter(tester, 'service-name', 'Fugenarbeiten');
      await enter(tester, 'service-description', '');
      await enter(tester, 'service-short', 'Silikon- und Acrylfugen.');
      await tapVisible(tester, find.byKey(const ValueKey('icon-bathtub')));
      await tapVisible(tester, find.byKey(const ValueKey('service-show-now')));
      await tapVisible(tester, find.byKey(const ValueKey('service-save')));

      expect(backend.catalogCalls.single.body, {
        'name': 'Fugenarbeiten',
        'icon': 'bathtub',
        'short_description': 'Silikon- und Acrylfugen.',
        'description': null,
        'is_active': true,
      });
      expect(find.text('Leistung angelegt.'), findsOneWidget);
      expect(find.text('Fragen im Anfrageformular'), findsOneWidget);
      expect(find.text('Noch keine Fragen.'), findsOneWidget);
      noLayoutErrors(tester, 'new service phone');
    });

    testWidgets('used service: only deactivate; unused one can be deleted', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen/1', backend);
      expect(find.byKey(const ValueKey('service-delete')), findsNothing);
      expect(find.text('Wird in 3 Anfragen verwendet und kann deshalb nur deaktiviert, nicht gelöscht werden.'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('service-toggle')));
      expect(backend.catalogCalls.single.path, '/admin/services/1/deactivate');
      expect(find.text('Deaktiviert: nicht im Katalog. Bestehende Anfragen bleiben unverändert.'), findsOneWidget);

      await openAdmin(tester, '/admin/leistungen/2', backend);
      await tapVisible(tester, find.byKey(const ValueKey('service-delete')));
      expect(find.text('„Gartenarbeiten“ wird mit allen Fragen endgültig gelöscht.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
      await tester.pumpAndSettle();
      expect(backend.catalogCalls.last.method, 'DELETE');
      expect(find.byKey(const ValueKey('catalog-service-2')), findsNothing);
      expect(find.byKey(const ValueKey('catalog-service-1')), findsOneWidget);
    });

    testWidgets('edit service details', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen/1', backend, size: tabletSize);
      expect(find.byKey(const ValueKey('service-slug')), findsNothing, reason: 'the slug stays after creation');
      await enter(tester, 'service-short', 'Boden- und Wandfliesen.');
      await tapVisible(tester, find.byKey(const ValueKey('service-save')));
      expect(backend.catalogCalls.single.method, 'PUT');
      expect(backend.catalogCalls.single.body['short_description'], 'Boden- und Wandfliesen.');
      expect(find.text('Leistung gespeichert.'), findsOneWidget);
      noLayoutErrors(tester, 'service tablet');
    });
  });

  group('Questions', () {
    testWidgets('cards show type, unit, required and usage; answered ones cannot be deleted', (tester) async {
      await openAdmin(tester, '/admin/leistungen/1', FakeBackend(), size: phoneSize);
      final card = find.byKey(const ValueKey('catalog-question-11'));
      for (final text in ['Zahl', 'm²', 'Pflicht', '3 Mal beantwortet']) {
        expect(find.descendant(of: card, matching: find.text(text)), findsOneWidget, reason: text);
      }
      expect(find.byKey(const ValueKey('question-delete-11')), findsNothing);
      noLayoutErrors(tester, 'questions phone');
    });

    testWidgets('new number question with unit and range', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('question-new')));

      await enter(tester, 'question-label', 'Wände streichen?');
      await tapVisible(tester, find.byKey(const ValueKey('question-save')));
      expect(find.text(painting), findsOneWidget);

      await enter(tester, 'question-label', 'Fugenlänge');
      await pick(tester, 'question-type', 'Zahl');
      await pick(tester, 'question-unit', 'm');
      await enter(tester, 'question-min', '1');
      await enter(tester, 'question-max', '0,5');
      await tapVisible(tester, find.byKey(const ValueKey('question-save')));
      expect(find.text('Das Maximum muss mindestens so groß sein wie das Minimum.'), findsOneWidget);
      expect(backend.catalogCalls, isEmpty);

      await enter(tester, 'question-max', '500');
      await tapVisible(tester, find.byKey(const ValueKey('question-required')));
      await tapVisible(tester, find.byKey(const ValueKey('question-save')));

      expect(backend.catalogCalls.single.path, '/admin/services/1/questions');
      expect(backend.catalogCalls.single.body, {
        'label': 'Fugenlänge',
        'help_text': null,
        'placeholder': null,
        'field_type': 'number',
        'category': 'allgemein',
        'unit': 'm',
        'min_value': 1,
        'max_value': 500,
        'is_required': true,
      });
      expect(find.text('Frage angelegt.'), findsOneWidget);
      expect(find.text('Fugenlänge'), findsOneWidget);
    });

    testWidgets('answered question: field type locked; server 409 shown in the dialog', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('question-edit-11')));
      expect(find.text('Die Frage wurde bereits beantwortet, der Feldtyp bleibt deshalb fest.'), findsOneWidget);
      final type = tester.widget(find.descendant(of: find.byKey(const ValueKey('question-type')), matching: find.byWidgetPredicate((w) => w is DropdownButton)));
      expect((type as DropdownButton).onChanged, isNull);
      await enter(tester, 'question-label', 'Fläche gesamt');
      await tapVisible(tester, find.byKey(const ValueKey('question-save')));
      expect(backend.catalogCalls.single.body['label'], 'Fläche gesamt');
      expect(backend.catalogCalls.single.body['field_type'], 'number');
      expect(find.text('Fläche gesamt'), findsOneWidget);
    });

    testWidgets('reorder and deactivate questions', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('question-11-down')));
      expectCall(backend.catalogCalls.single, 'PUT', '/admin/services/1/questions/order', {'ids': [12, 11]});
      await tapVisible(tester, find.byKey(const ValueKey('question-toggle-11')));
      expect(backend.catalogCalls.last.path, '/admin/questions/11/deactivate');
      expect(find.descendant(of: find.byKey(const ValueKey('catalog-question-11')), matching: find.text('Deaktiviert')), findsOneWidget);
    });
  });

  group('Options', () {
    testWidgets('add, refuse painting, edit, reorder', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen/1', backend);
      expect(find.text('Keramik  2 Mal gewählt'), findsOneWidget);
      expect(find.text('Naturstein  nie gewählt'), findsOneWidget);

      await enter(tester, 'option-new-12', 'Anstreichen');
      await tapVisible(tester, find.byKey(const ValueKey('option-add-12')));
      expect(find.text(painting), findsOneWidget);
      expect(backend.catalogCalls, isEmpty);

      await enter(tester, 'option-new-12', 'Feinsteinzeug');
      await tapVisible(tester, find.byKey(const ValueKey('option-add-12')));
      expectCall(backend.catalogCalls.single, 'POST', '/admin/questions/12/options', {'label': 'Feinsteinzeug'});
      expect(find.textContaining('Feinsteinzeug'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('option-101-down')));
      expect(backend.catalogCalls.last.body, {'ids': [102, 101, 1001]});

      await tapVisible(tester, find.byKey(const ValueKey('option-menu-102')));
      await tapVisible(tester, find.text('Bearbeiten').last);
      await enter(tester, 'option-label', 'Naturstein (poliert)');
      await tapVisible(tester, find.byKey(const ValueKey('option-save')));
      expectCall(backend.catalogCalls.last, 'PUT', '/admin/options/102', {'label': 'Naturstein (poliert)'});
      expect(find.textContaining('Naturstein (poliert)'), findsOneWidget);
    });

    testWidgets('deactivate all options warns; only unused options can be deleted', (tester) async {
      final backend = FakeBackend();
      await openAdmin(tester, '/admin/leistungen/1', backend);

      await tapVisible(tester, find.byKey(const ValueKey('option-menu-101')));
      expect(find.text('Löschen'), findsNothing, reason: 'Keramik was chosen in requests');
      await tapVisible(tester, find.text('Deaktivieren').last);
      expect(backend.catalogCalls.last.path, '/admin/options/101/deactivate');
      expect(find.byKey(const ValueKey('question-hidden-12')), findsNothing);

      await tapVisible(tester, find.byKey(const ValueKey('option-menu-102')));
      await tapVisible(tester, find.text('Deaktivieren').last);
      expect(find.text('Ohne aktive Antwortoption wird diese Frage im Formular nicht angezeigt.'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('option-menu-102')));
      await tapVisible(tester, find.text('Löschen').last);
      expect(find.text('„Naturstein“ wird endgültig gelöscht.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
      await tester.pumpAndSettle();
      expectCall(backend.catalogCalls.last, 'DELETE', '/admin/options/102');
      expect(find.byKey(const ValueKey('catalog-option-102')), findsNothing);
    });
  });

  group('Admin chat', () {
    FakeBackend withChats() {
      final backend = FakeBackend()
        ..seedRequest()
        ..seedRequest();
      backend
        ..seedMessage(2, 'Danke für das Angebot.', fromCustomer: true)
        ..seedMessage(2, 'Gern geschehen!')
        ..seedMessage(1, 'Wann können Sie kommen?', fromCustomer: true)
        ..seedMessage(1, 'Bitte vorher anrufen.', fromCustomer: true);
      backend.messages[2]!.first['is_read'] = true;
      return backend;
    }

    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('inbox: newest first, unread badge, filter ($label)', (tester) async {
        final backend = withChats();
        await openAdmin(tester, '/admin/nachrichten', backend, size: size);
        expect(find.text('2 ungelesene Nachrichten'), findsOneWidget);
        expect(find.byKey(const ValueKey('unread-1')), findsOneWidget);
        expect(find.text('2 ungelesen'), findsOneWidget);
        expect(find.byKey(const ValueKey('unread-2')), findsNothing);
        expect(find.text('BROVIAL: Gern geschehen!'), findsOneWidget);
        expect(tester.getTopLeft(find.byKey(const ValueKey('conversation-1'))).dy, lessThan(tester.getTopLeft(find.byKey(const ValueKey('conversation-2'))).dy));
        noLayoutErrors(tester, 'inbox $label');

        await tapVisible(tester, find.byKey(const ValueKey('inbox-unread')));
        expect(find.byKey(const ValueKey('conversation-1')), findsOneWidget);
        expect(find.byKey(const ValueKey('conversation-2')), findsNothing);
      });
    }

    testWidgets('read and reply; messages are then read', (tester) async {
      final backend = withChats();
      await openAdmin(tester, '/admin/nachrichten', backend, size: tabletSize);
      await tapVisible(tester, find.byKey(const ValueKey('conversation-1')));

      expect(find.text('Chat BR-2026-000001'), findsOneWidget);
      expect(find.text('Wann können Sie kommen?'), findsOneWidget);
      expect(find.text('Max Mustermann'), findsNWidgets(2), reason: 'sender name on both customer bubbles');
      await tester.enterText(find.byKey(const ValueKey('chat-input')), 'Am Dienstag ab 8 Uhr.');
      await tester.tap(find.byKey(const ValueKey('chat-send')));
      await tester.pumpAndSettle();

      final sent = backend.requests.lastWhere((r) => r.method == 'POST');
      expect(sent.url.path, '/api/requests/1/messages');
      expect(sent.headers['Authorization'], 'Bearer token-admin');
      expect(find.text('Am Dienstag ab 8 Uhr.'), findsOneWidget);
      final bubble = tester.getTopRight(find.byKey(ValueKey('message-${backend.messages[1]!.last['id']}')));
      expect(bubble.dx, greaterThan(tabletSize.width / 2), reason: 'own messages on the right');
      noLayoutErrors(tester, 'admin chat tablet');

      await openAdmin(tester, '/admin/nachrichten', backend, size: tabletSize);
      expect(find.text('Alle Nachrichten gelesen'), findsOneWidget);
      expect(find.text('BROVIAL: Am Dienstag ab 8 Uhr.'), findsOneWidget);
    });

    testWidgets('read receipt on own messages', (tester) async {
      final backend = FakeBackend()..seedRequest();
      backend.seedMessage(1, 'Wir kommen am Dienstag.')['is_read'] = true;
      await openAdmin(tester, '/admin/anfragen/1/chat', backend);
      expect(find.textContaining('· gelesen'), findsOneWidget);
    });

    testWidgets('request page and dashboard lead to the chat', (tester) async {
      final backend = withChats();
      await openAdmin(tester, '/admin/anfragen/1', backend);
      await tapVisible(tester, find.byKey(const ValueKey('open-chat')));
      expect(find.text('Chat BR-2026-000001'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('chat-open-request')));
      expect(find.byKey(const ValueKey('open-chat')), findsOneWidget);

      await openAdmin(tester, '/admin', backend);
      await tapVisible(tester, find.byKey(const ValueKey('kpi-messages')));
      expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('inbox-unread'))).selected, isTrue);
    });

    testWidgets('customers cannot open the admin inbox', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/admin/nachrichten', storedToken: 'token-customer');
      expect(find.byType(HomePage), findsOneWidget);
    });
  });
}
