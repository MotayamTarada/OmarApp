import 'package:brovial/core/l10n/app_localizations.dart';
import 'package:brovial/core/theme/app_theme.dart';
import 'package:brovial/core/widgets/not_connected_badge.dart';
import 'package:brovial/features/home/home_page.dart';
import 'package:brovial/features/request_form/engine/answer_validation.dart';
import 'package:brovial/features/request_form/engine/question_field.dart';
import 'package:brovial/models/form_answer.dart';
import 'package:brovial/models/media_attachment.dart';
import 'package:brovial/models/question.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'helpers/fake_backend.dart';

final List<Question> allTypes = Question.listFromJson(FakeBackend.allTypesQuestions());
Question byId(int id) => allTypes.firstWhere((q) => q.id == id);

/// Renders [questions] as QuestionFields in a bare app (no router/API),
/// keeping answers in [answers] like the form controller does.
Future<Map<int, FormAnswer?>> pumpFields(
  WidgetTester tester,
  List<Question> questions, {
  Size size = desktopSize,
  Map<int, String> errors = const {},
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final answers = <int, FormAnswer?>{};
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('de'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (final q in questions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: QuestionField(
                      key: ValueKey('q${q.id}'),
                      question: q,
                      answer: answers[q.id],
                      errorText: errors[q.id],
                      onChanged: (a) => setState(() => answers[q.id] = a),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return answers;
}

/// Fails with [where] if a layout error (e.g. overflow) happened since the last check.
void noLayoutErrors(WidgetTester tester, String where) =>
    expect(tester.takeException(), isNull, reason: 'layout error at: $where');

Finder inQuestion(String key, Finder matching) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: matching);

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterVisible(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

void main() {
  late AppLocalizations l10n;
  setUpAll(() async => l10n = await AppLocalizations.delegate.load(const Locale('de')));

  group('validateAnswer (German messages, same rules as the API)', () {
    test('required vs optional empty answers', () {
      expect(validateAnswer(byId(161), null, l10n), 'Bitte beantworten Sie diese Frage.');
      expect(validateAnswer(byId(161), const ChoiceAnswer({}), l10n), 'Bitte beantworten Sie diese Frage.');
      expect(validateAnswer(byId(163), null, l10n), isNull);
      expect(validateAnswer(byId(169), const TextAnswer('   '), l10n), isNull);
    });

    test('numbers: format, decimals, min and max', () {
      final area = byId(162); // m², 10–5000
      expect(validateAnswer(area, const NumberAnswer('abc'), l10n), 'Bitte eine gültige Zahl eingeben, z. B. 12,5.');
      expect(validateAnswer(area, const NumberAnswer('1,2,3'), l10n), 'Bitte eine gültige Zahl eingeben, z. B. 12,5.');
      expect(validateAnswer(area, const NumberAnswer('12,555'), l10n), 'Bitte höchstens 2 Nachkommastellen angeben.');
      expect(validateAnswer(area, const NumberAnswer('5'), l10n), 'Der Wert muss mindestens 10 betragen.');
      expect(validateAnswer(area, const NumberAnswer('5001'), l10n), 'Der Wert darf höchstens 5.000 betragen.');
      expect(validateAnswer(area, const NumberAnswer('42,5'), l10n), isNull);
      expect(validateAnswer(area, const NumberAnswer('42.5'), l10n), isNull);
      expect(const NumberAnswer('42,5').value, 42.5);
    });

    test('text length limits: 255 single-line, 5000 multi-line', () {
      expect(validateAnswer(byId(168), TextAnswer('x' * 256), l10n), 'Höchstens 255 Zeichen.');
      expect(validateAnswer(byId(168), TextAnswer('x' * 255), l10n), isNull);
      expect(validateAnswer(byId(169), TextAnswer('x' * 5001), l10n), 'Höchstens 5000 Zeichen.');
    });

    test('a choice must reference options of this question', () {
      expect(validateAnswer(byId(161), const ChoiceAnswer({1610}), l10n), isNull);
      expect(validateAnswer(byId(161), const ChoiceAnswer({1640}), l10n), isNotNull);
      expect(validateAnswer(byId(161), const ChoiceAnswer({1610, 1611}), l10n), isNotNull);
      expect(validateAnswer(byId(164), const ChoiceAnswer({1640, 1641}), l10n), isNull);
    });
  });

  group('QuestionField renders all 7 field types', () {
    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('layout without overflow ($label)', (tester) async {
        await pumpFields(tester, allTypes, size: size);

        for (final q in allTypes) {
          final title = q.isRequired ? '${q.label} *' : q.label;
          expect(find.text(title), findsOneWidget, reason: q.label);
        }
        expect(inQuestion('q161', find.byIcon(Icons.radio_button_off)), findsNWidgets(3));
        expect(inQuestion('q164', find.byIcon(Icons.check_box_outline_blank)), findsNWidgets(3));
        expect(inQuestion('q162', find.text('m²')), findsOneWidget);
        expect(inQuestion('q163', find.text('Stück')), findsOneWidget);
        expect(inQuestion('q166', find.text('Ja')), findsOneWidget);
        expect(inQuestion('q166', find.text('Nein')), findsOneWidget);
        expect(inQuestion('q167', find.text('Datum wählen')), findsOneWidget);
        expect(find.text('Baujahr, bekannte Mängel …'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('single choice selects exactly one option, tap again clears', (tester) async {
      final answers = await pumpFields(tester, [byId(161)]);
      await tester.tap(find.text('Wohnung'));
      await tester.pumpAndSettle();
      expect((answers[161]! as ChoiceAnswer).optionIds, {1610});

      await tester.tap(find.text('Gewerbe'));
      await tester.pumpAndSettle();
      expect((answers[161]! as ChoiceAnswer).optionIds, {1612});
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);

      await tester.tap(find.text('Gewerbe'));
      await tester.pumpAndSettle();
      expect(answers[161], isNull);
    });

    testWidgets('multi choice collects several options', (tester) async {
      final answers = await pumpFields(tester, [byId(164)]);
      final option = find.ancestor(of: find.text('Elektro'), matching: find.byWidgetPredicate(
        (widget) => widget is Material && widget.shape is StadiumBorder,
      ));
      expect(option, findsOneWidget);
      expect(tester.getSize(option).height, greaterThanOrEqualTo(48));
      await tester.tap(find.text('Elektro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Böden'));
      await tester.pumpAndSettle();
      expect((answers[164]! as ChoiceAnswer).optionIds, {1640, 1642});

      await tester.tap(find.text('Elektro'));
      await tester.pumpAndSettle();
      expect((answers[164]! as ChoiceAnswer).optionIds, {1642});
    });

    testWidgets('number accepts German decimals and filters letters', (tester) async {
      final answers = await pumpFields(tester, [byId(162)]);
      final field = inQuestion('q162', find.byType(TextFormField));

      await tester.enterText(field, '42,5');
      expect((answers[162]! as NumberAnswer).value, 42.5);

      await tester.enterText(field, 'abc');
      expect(answers[162], isNull, reason: 'letters are filtered out, field stays empty');
    });

    testWidgets('boolean distinguishes "Nein" from unanswered', (tester) async {
      final answers = await pumpFields(tester, [byId(166)]);
      expect(answers[166], isNull);
      await tester.tap(find.text('Nein'));
      await tester.pumpAndSettle();
      expect((answers[166]! as BoolAnswer).value, isFalse);
      await tester.tap(find.text('Ja'));
      await tester.pumpAndSettle();
      expect((answers[166]! as BoolAnswer).value, isTrue);
    });

    testWidgets('date opens the German calendar and shows dd.MM.yyyy', (tester) async {
      final answers = await pumpFields(tester, [byId(167)]);
      await tester.tap(find.text('Datum wählen'));
      await tester.pumpAndSettle();
      expect(find.text('Abbrechen'), findsOneWidget);

      await tester.tap(find.text('15').last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      final picked = (answers[167]! as DateAnswer).date;
      expect(picked, DateTime(now.year, now.month, 15));
      expect(find.text('15.${now.month.toString().padLeft(2, '0')}.${now.year}'), findsOneWidget);
      expect(formatApiDate(picked), '${now.year}-${now.month.toString().padLeft(2, '0')}-15');

      await tester.tap(find.byTooltip('Datum entfernen'));
      await tester.pumpAndSettle();
      expect(answers[167], isNull);
    });

    testWidgets('text and textarea', (tester) async {
      final answers = await pumpFields(tester, [byId(168), byId(169)]);
      await tester.enterText(inQuestion('q168', find.byType(TextFormField)), 'EG, kein Aufzug');
      await tester.enterText(inQuestion('q169', find.byType(TextFormField)), 'Zeile 1\nZeile 2');
      expect((answers[168]! as TextAnswer).text, 'EG, kein Aufzug');
      expect((answers[169]! as TextAnswer).text, 'Zeile 1\nZeile 2');
    });

    testWidgets('error text is shown for every type', (tester) async {
      await pumpFields(
        tester,
        allTypes,
        errors: {for (final q in allTypes) q.id: 'Fehler ${q.id}'},
        size: phoneSize,
      );
      for (final q in allTypes) {
        expect(find.text('Fehler ${q.id}'), findsOneWidget, reason: q.fieldType.name);
      }
    });
  });

  group('Anfrageformular', () {
    for (final (label, size) in [('phone', phoneSize), ('desktop', desktopSize)]) {
      testWidgets('full flow: 2 services, all field types, validation, media, submit ($label)', (tester) async {
        final app = await pumpBrovialApp(
          tester,
          size: size,
          initialLocation: '/anfrage',
          storedToken: 'token-customer',
        );
        final next = find.byKey(const ValueKey('form-primary'));
        const black = Color(0xFF111111);
        final toolbar = tester.widget<AppBar>(find.byType(AppBar));
        expect(toolbar.backgroundColor, black);
        expect(toolbar.toolbarHeight, 56);
        expect(find.text('Neue Anfrage'), findsNothing);
        expect(find.textContaining(RegExp(r'Schritt [1-3] von 3')), findsNothing);

        double? progress() => tester.widget<LinearProgressIndicator>(
          find.byKey(const ValueKey('request-form-progress')),
        ).value;
        expect(progress(), 1 / 3);

        // Step 1: nothing selected → error
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(find.text('Bitte wählen Sie mindestens eine Leistung aus.'), findsOneWidget);

        await tapVisible(tester, find.byKey(const ValueKey('select-service-5')));
        await tapVisible(tester, find.byKey(const ValueKey('select-service-16')));
        if (size == desktopSize) expect(find.text('2 Leistungen ausgewählt'), findsOneWidget);
        noLayoutErrors(tester, 'step 1');
        await tester.tap(next);
        await tester.pumpAndSettle();

        expect(progress(), 2 / 3);

        // Step 2: one section per service, required answers enforced
        expect(find.text('Neue Anfrage'), findsNothing);
        expect(find.textContaining(RegExp(r'Schritt [1-3] von 3')), findsNothing);
        expect(find.text('Angaben zu Ihren Leistungen'), findsOneWidget);
        expect(find.text('Spachtelarbeiten Q1–Q4'), findsWidgets);
        expect(find.text('Komplettsanierung'), findsWidgets);
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(find.text('Bitte prüfen Sie die markierten Angaben.'), findsOneWidget);
        // Required: Spachtel 25, 26 + Komplett 161, 162, 166
        expect(find.text('Bitte beantworten Sie diese Frage.'), findsNWidgets(5));
        noLayoutErrors(tester, 'step 2 with errors');

        await tapVisible(tester, inQuestion('question-5-25', find.text('Q2 – Stufe')));
        await enterVisible(tester, inQuestion('question-5-26', find.byType(TextFormField)), '42,5');
        await tapVisible(tester, inQuestion('question-16-161', find.text('Wohnung')));
        await enterVisible(tester, inQuestion('question-16-162', find.byType(TextFormField)), '5');
        await enterVisible(tester, inQuestion('question-16-163', find.byType(TextFormField)), '4');
        await tapVisible(tester, inQuestion('question-16-164', find.text('Elektro')));
        await tapVisible(tester, inQuestion('question-16-164', find.text('Sanitär')));
        await tapVisible(tester, inQuestion('question-16-166', find.text('Ja')));
        await enterVisible(tester, inQuestion('question-16-168', find.byType(TextFormField)), 'EG');
        await enterVisible(tester, inQuestion('question-16-169', find.byType(TextFormField)), 'Zeile 1\nZeile 2');

        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(find.text('Der Wert muss mindestens 10 betragen.'), findsOneWidget);
        expect(find.text('Bitte beantworten Sie diese Frage.'), findsNothing);

        await enterVisible(tester, inQuestion('question-16-162', find.byType(TextFormField)), '120');
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(progress(), 1);

        // Step 3: address prefilled from the profile
        expect(find.text('Neue Anfrage'), findsNothing);
        expect(find.textContaining(RegExp(r'Schritt [1-3] von 3')), findsNothing);
        expect(find.text('Ort, Termin und Beschreibung'), findsOneWidget);
        expect(find.text('Beispielweg 12'), findsOneWidget);
        noLayoutErrors(tester, 'step 3');

        // Back keeps the answers
        await tester.tap(find.text('Zurück'));
        await tester.pumpAndSettle();
        expect(find.text('42,5'), findsOneWidget);
        await tester.tap(next);
        await tester.pumpAndSettle();

        await enterVisible(tester, find.byKey(const ValueKey('detail-zip')), '1234');
        await enterVisible(tester, find.byKey(const ValueKey('detail-description')), 'Bitte vorher anrufen.');

        // Media: type and size limits
        app.picker.nextPick = [
          FakeMediaPicker.file('wand.jpg', size: 2 * 1024 * 1024, mimeType: 'image/jpeg'),
          FakeMediaPicker.file('rundgang.mp4', size: 20 * 1024 * 1024),
          FakeMediaPicker.file('animation.gif', size: 1000, mimeType: 'image/gif'),
          FakeMediaPicker.file('riesig.mov', size: 101 * 1024 * 1024),
          FakeMediaPicker.file('plan.pdf', size: 1000),
          FakeMediaPicker.file('iphone.heic', size: 1000, mimeType: 'image/heic'),
          FakeMediaPicker.file('clip.webm', size: 1000),
        ];
        expect(find.byType(NotConnectedBadge), findsNothing, reason: 'upload is connected now');
        await tapVisible(tester, find.text('Fotos oder Videos wählen'));
        expect(find.text('wand.jpg'), findsOneWidget);
        expect(find.text('Foto · 2,0 MB'), findsOneWidget);
        expect(find.text('rundgang.mp4'), findsOneWidget);
        expect(find.text('Video · 20,0 MB'), findsOneWidget);
        expect(find.text('„animation.gif“ ist kein unterstütztes Foto- oder Videoformat.'), findsOneWidget);
        expect(find.text('„riesig.mov“ ist zu groß (maximal 100 MB).'), findsOneWidget);
        expect(find.text('„iphone.heic“ ist kein unterstütztes Foto- oder Videoformat.'), findsOneWidget);
        expect(find.text('„clip.webm“ ist kein unterstütztes Foto- oder Videoformat.'), findsOneWidget);
        expect(find.text('„plan.pdf“ ist kein unterstütztes Foto- oder Videoformat.'), findsOneWidget);
        expect(find.text('2 von 10 Dateien'), findsOneWidget);
        noLayoutErrors(tester, 'media added');

        // Invalid zip blocks sending
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(find.text('Die Postleitzahl muss aus 5 Ziffern bestehen.'), findsOneWidget);
        expect(app.backend.submittedRequests, isEmpty);

        await enterVisible(tester, find.byKey(const ValueKey('detail-zip')), '10115');
        await tester.tap(next);
        await tester.pumpAndSettle();

        // Success
        expect(find.text('Vielen Dank! Ihre Anfrage ist eingegangen.'), findsOneWidget);
        expect(find.text('BR-2026-000001'), findsOneWidget);
        expect(find.text('Alle Dateien wurden hochgeladen.'), findsOneWidget);
        expect(app.backend.uploads.map((u) => u.filename), ['wand.jpg', 'rundgang.mp4']);
        expect(app.backend.uploads.every((u) => u.requestId == 1), isTrue);
        expect(find.text('Hochgeladen'), findsNWidgets(2));
        noLayoutErrors(tester, 'success view');

        // Exactly what the API receives
        final body = app.backend.submittedRequests.single;
        expect(body['zip'], '10115');
        expect(body['street'], 'Beispielweg 12');
        expect(body['description'], 'Bitte vorher anrufen.');
        final services = (body['services'] as List).cast<Map<String, dynamic>>();
        expect(services.map((s) => s['service_id']), [5, 16]);
        Map<int, Object?> answersOf(int i) => {
              for (final a in (services[i]['answers'] as List).cast<Map<String, dynamic>>())
                a['question_id'] as int: a['option_ids'] ?? a['value'],
            };
        expect(answersOf(0), {25: [52], 26: 42.5});
        expect(answersOf(1), {
          161: [1610],
          162: 120.0,
          163: 4.0,
          164: [1640, 1641],
          166: true,
          168: 'EG',
          169: 'Zeile 1\nZeile 2',
        });

        // The new request shows up in "Meine Anfragen"
        await tapVisible(tester, find.text('Zu meinen Anfragen'));
        expect(find.text('BR-2026-000001'), findsOneWidget);
        expect(find.text('Neu'), findsOneWidget);
        noLayoutErrors(tester, 'requests list');
      });
    }

    testWidgets('server field errors (422) jump back to the question', (tester) async {
      final backend = FakeBackend()
        ..requestFieldErrors = {'service.5.question.26': 'Diese Fläche ist unplausibel.'};
      await pumpBrovialApp(
        tester,
        backend: backend,
        initialLocation: '/anfrage?leistung=5',
        storedToken: 'token-customer',
      );
      final next = find.byKey(const ValueKey('form-primary'));
      // Preselected trade: the form starts at its questions.
      await tapVisible(tester, inQuestion('question-5-25', find.text('Q1 – Stufe')));
      await enterVisible(tester, inQuestion('question-5-26', find.byType(TextFormField)), '99999');
      await tester.tap(next);
      await tester.pumpAndSettle();
      await tester.tap(next); // send
      await tester.pumpAndSettle();

      expect(backend.submittedRequests, hasLength(1));
      expect(find.text('Spachtelarbeiten Q1–Q4'), findsOneWidget);
      expect(find.text('Diese Fläche ist unplausibel.'), findsOneWidget);
      expect(find.text('Bitte prüfen Sie die markierten Angaben.'), findsOneWidget);
    });

    testWidgets('deselected services are not sent', (tester) async {
      final app = await pumpBrovialApp(tester, initialLocation: '/anfrage?leistung=5', storedToken: 'token-customer');
      await tester.tap(find.text('Zurück')); // a preselected trade starts at its questions
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('select-service-1')));
      final next = find.byKey(const ValueKey('form-primary'));
      await tester.tap(next);
      await tester.pumpAndSettle();
      await enterVisible(tester, inQuestion('question-1-100', find.byType(TextFormField)), '30');

      await tester.tap(find.text('Zurück'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('select-service-1'))); // deselect
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('Elektroinstallation'), findsNothing);

      await tapVisible(tester, inQuestion('question-5-25', find.text('Q1 – Stufe')));
      await enterVisible(tester, inQuestion('question-5-26', find.byType(TextFormField)), '10');
      await tester.tap(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();

      final services = app.backend.submittedRequests.single['services'] as List;
      expect(services.map((s) => (s as Map)['service_id']), [5]);
    });

    testWidgets('at most 10 files', (tester) async {
      final app = await pumpBrovialApp(tester, initialLocation: '/anfrage?leistung=5', storedToken: 'token-customer');
      final next = find.byKey(const ValueKey('form-primary'));
      // Preselected trade: the form starts at its questions.
      await tapVisible(tester, inQuestion('question-5-25', find.text('Q1 – Stufe')));
      await enterVisible(tester, inQuestion('question-5-26', find.byType(TextFormField)), '10');
      await tester.tap(next);
      await tester.pumpAndSettle();

      app.picker.nextPick = [
        for (var i = 1; i <= 12; i++) FakeMediaPicker.file('foto$i.jpg', size: 1000, mimeType: 'image/jpeg'),
      ];
      await tapVisible(tester, find.text('Fotos oder Videos wählen'));
      expect(find.text('10 von 10 Dateien'), findsOneWidget);
      expect(find.text('Es sind maximal 10 Dateien möglich.'), findsOneWidget);
      final add = tester.widget<OutlinedButton>(
        find.ancestor(of: find.text('Fotos oder Videos wählen'), matching: find.byWidgetPredicate((w) => w is OutlinedButton)),
      );
      expect(add.onPressed, isNull, reason: 'button disabled when full');

      await tapVisible(tester, find.byTooltip('„foto1.jpg“ entfernen'));
      expect(find.text('9 von 10 Dateien'), findsOneWidget);
    });

    /// Opens the form for service 5, answers the required questions and
    /// stops on step 3 (details & media).
    Future<TestApp> openDetailsStep(WidgetTester tester, {FakeBackend? backend, Size size = desktopSize}) async {
      final app = await pumpBrovialApp(
        tester,
        backend: backend,
        size: size,
        initialLocation: '/anfrage?leistung=5',
        storedToken: 'token-customer',
      );
      final next = find.byKey(const ValueKey('form-primary'));
      // Preselected trade: the form starts at its questions.
      await tapVisible(tester, inQuestion('question-5-25', find.text('Q1 – Stufe')));
      await enterVisible(tester, inQuestion('question-5-26', find.byType(TextFormField)), '10');
      await tester.tap(next);
      await tester.pumpAndSettle();
      return app;
    }

    testWidgets('picked photos get a thumbnail, videos an icon', (tester) async {
      final app = await openDetailsStep(tester, size: phoneSize);
      app.picker.nextPick = [
        XFile.fromData(tinyPng, name: 'wand.png', path: 'wand.png', mimeType: 'image/png'),
        FakeMediaPicker.file('rundgang.mp4', size: 5 * 1024 * 1024),
      ];
      await tapVisible(tester, find.text('Fotos oder Videos wählen'));
      // Decoding the preview runs in the engine: give it real time.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pumpAndSettle();

      final photoTile = find.byKey(ValueKey('media-wand.png-${tinyPng.length}'));
      final videoTile = find.byKey(const ValueKey('media-rundgang.mp4-${5 * 1024 * 1024}'));
      expect(find.descendant(of: photoTile, matching: find.byType(RawImage)), findsOneWidget);
      expect(find.descendant(of: videoTile, matching: find.byIcon(Icons.videocam_outlined)), findsOneWidget);
      noLayoutErrors(tester, 'media list with thumbnails');
    });

    testWidgets('failed upload shows the server message and can be retried', (tester) async {
      final backend = FakeBackend()..failUploadNames.add('kaputt.jpg');
      final app = await openDetailsStep(tester, backend: backend);
      app.picker.nextPick = [
        FakeMediaPicker.file('kaputt.jpg', size: 1000, mimeType: 'image/jpeg'),
        FakeMediaPicker.file('gut.png', size: 1000, mimeType: 'image/png'),
      ];
      await tapVisible(tester, find.text('Fotos oder Videos wählen'));
      await tester.tap(find.byKey(const ValueKey('form-primary')));
      await tester.pumpAndSettle();

      expect(find.text('Vielen Dank! Ihre Anfrage ist eingegangen.'), findsOneWidget);
      expect(find.text('1 Datei konnte nicht hochgeladen werden.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('upload-kaputt.jpg')),
          matching: find.textContaining('Dieser Dateityp wird nicht unterstützt.'),
        ),
        findsOneWidget,
      );
      expect(backend.uploads.map((u) => u.filename), ['gut.png']);

      backend.failUploadNames.clear();
      await tapVisible(
        tester,
        find.descendant(of: find.byKey(const ValueKey('upload-kaputt.jpg')), matching: find.text('Erneut versuchen')),
      );
      expect(find.text('Alle Dateien wurden hochgeladen.'), findsOneWidget);
      expect(backend.uploads.map((u) => u.filename), ['gut.png', 'kaputt.jpg']);
    });

    test('MediaLimits recognises types by MIME type or extension', () {
      expect(MediaLimits.kindOf(name: 'a.JPG'), MediaKind.image);
      expect(MediaLimits.kindOf(name: 'a.heic'), isNull, reason: 'server accepts JPG/PNG/WebP only');
      expect(MediaLimits.kindOf(name: 'a.webm'), isNull);
      expect(MediaLimits.kindOf(name: 'a.mov'), MediaKind.video);
      expect(MediaLimits.kindOf(name: 'a.MP4', mimeType: 'video/mp4'), MediaKind.video);
      expect(MediaLimits.kindOf(name: 'a', mimeType: 'video/mp4'), isNull, reason: 'server requires an extension');
      expect(MediaLimits.kindOf(name: 'a.mp4', mimeType: 'image/png'), isNull, reason: 'extension/type mismatch');
      expect(MediaLimits.kindOf(name: 'a.jpg', mimeType: 'image/gif'), isNull);
      expect(MediaLimits.kindOf(name: 'a.svg'), isNull);
      expect(MediaLimits.kindOf(name: 'a.jpg', mimeType: 'application/octet-stream'), MediaKind.image);
    });

    testWidgets('admins cannot open the customer request form', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/anfrage', storedToken: 'token-admin');
      expect(find.byType(HomePage), findsOneWidget);
    });
  });

  group('Meine Anfragen', () {
    testWidgets('list and detail show the stored answers in German format', (tester) async {
      final backend = FakeBackend()..seedRequest(status: 'angebot_erstellt');
      await pumpBrovialApp(tester, backend: backend, initialLocation: '/anfragen', storedToken: 'token-customer', size: phoneSize);

      expect(find.text('BR-2026-000001'), findsOneWidget);
      expect(find.text('Angebot erstellt'), findsOneWidget);
      expect(find.text('Erstellt am 27.11.2026'), findsOneWidget);
      expect(find.text('Wunschtermin: 10.01.2027'), findsOneWidget);

      await tapVisible(tester, find.text('BR-2026-000001'));
      expect(find.text('Q2 – Stufe'), findsOneWidget);
      expect(find.text('42,5 m²'), findsOneWidget);
      expect(find.text('Ja'), findsOneWidget);
      expect(find.text('Hinweis: Wohnzimmer'), findsOneWidget);
      expect(find.text('Musterweg 5, 10437 Berlin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('detail loads photo previews with the JWT; videos show name and size', (tester) async {
      final backend = FakeBackend()..seedRequest(withMedia: true);
      await pumpBrovialApp(tester, backend: backend, initialLocation: '/anfragen/1', storedToken: 'token-customer');

      expect(find.text('Fotos und Videos'), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const ValueKey('request-media-1')), matching: find.byType(Image)),
        findsOneWidget,
      );
      expect(find.text('rundgang.mp4'), findsOneWidget);
      expect(find.text('20,0 MB'), findsOneWidget);
      final download = backend.requests.singleWhere((r) => r.url.path.endsWith('/requests/1/media/1'));
      expect(download.headers['Authorization'], 'Bearer token-customer');
      expect(backend.requests.where((r) => r.url.path.endsWith('/media/2')), isEmpty, reason: 'videos are not downloaded for a preview');

      final semantics = tester.ensureSemantics();
      await tester.pump();
      expect(find.bySemanticsLabel('Foto „wand.png“ vergrößern'), findsOneWidget);
      semantics.dispose();

      await tapVisible(tester, find.descendant(of: find.byKey(const ValueKey('request-media-1')), matching: find.byType(InkWell)));
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.tap(find.byTooltip('Schließen'));
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
    });

    testWidgets('empty list and unknown request', (tester) async {
      await pumpBrovialApp(tester, initialLocation: '/anfragen', storedToken: 'token-customer');
      expect(find.text('Sie haben noch keine Anfragen gestellt.'), findsOneWidget);

      await pumpBrovialApp(tester, initialLocation: '/anfragen/99', storedToken: 'token-customer');
      expect(find.text('Seite nicht gefunden'), findsOneWidget);
    });
  });
}
