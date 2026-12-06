// Optional smoke test of the app's API layer against the real PHP backend.
// Skipped unless a URL is passed:
//
//   flutter test test/live_api_test.dart --dart-define=LIVE_API_URL=http://localhost:8080/OmarApp/Backend/api
//
// Logs in with the seeded demo customer. Tests that write data only run with
// --dart-define=LIVE_API_WRITE=true; Backend/tests/api_test.php deletes it again.
import 'dart:convert';
import 'dart:typed_data';

import 'package:brovial/core/api/api_client.dart';
import 'package:brovial/core/api/api_exception.dart';
import 'package:brovial/core/formatting.dart';
import 'package:brovial/core/storage/token_storage.dart';
import 'package:brovial/models/admin_calendar.dart';
import 'package:brovial/models/appointment.dart';
import 'package:brovial/models/form_answer.dart';
import 'package:brovial/models/invoice.dart';
import 'package:brovial/models/media_attachment.dart';
import 'package:brovial/models/offer.dart';
import 'package:brovial/models/question.dart';
import 'package:brovial/models/request_draft.dart';
import 'package:brovial/models/service_request.dart';
import 'package:brovial/models/user.dart';
import 'package:brovial/providers/auth_provider.dart';
import 'package:brovial/services/admin_api.dart';
import 'package:brovial/services/auth_api.dart';
import 'package:brovial/services/catalog_api.dart';
import 'package:brovial/services/customer_api.dart';
import 'package:brovial/services/requests_api.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

const liveUrl = String.fromEnvironment('LIVE_API_URL');

void main() {
  final skip = liveUrl.isEmpty ? 'set --dart-define=LIVE_API_URL=... to run' : null;

  late InMemoryTokenStorage storage;
  late ApiClient api;

  setUp(() {
    storage = InMemoryTokenStorage();
    api = ApiClient(baseUrl: liveUrl, tokenStorage: storage);
  });

  test('catalog: 15 public services, no painting or garden work, questions parse', () async {
    final catalog = CatalogApi(api);
    final services = await catalog.fetchServices();
    expect(services, hasLength(15));
    expect(
      services.where((s) => RegExp('maler|streich', caseSensitive: false).hasMatch(s.name)),
      isEmpty,
    );

    for (final service in services) {
      final questions = await catalog.fetchQuestions(service.id);
      expect(questions.length, service.questionCount, reason: service.name);
      expect(questions.length, greaterThanOrEqualTo(4), reason: service.name);
    }

    final spachtel = await catalog.fetchQuestions(5);
    expect(spachtel.first.options.map((o) => o.label).first, startsWith('Q1'));
    expect(spachtel.any((q) => q.unit == QuantityUnit.squareMeters), isTrue);
  }, skip: skip);

  test('login, /auth/me, logout with the demo customer', () async {
    final auth = AuthProvider(authApi: AuthApi(api), tokenStorage: storage, apiClient: api);
    final user = await auth.login(email: 'kunde@brovial.de', password: 'Kunde!2026');
    expect(user.email, 'kunde@brovial.de');
    expect(await storage.readToken(), isNotNull);

    final me = await AuthApi(api).me();
    expect(me.id, user.id);

    await auth.logout();
    expect(await storage.readToken(), isNull);
  }, skip: skip);

  // Writes data: registers an apitest+… customer and creates one request.
  // Remove it afterwards with: php Backend/tests/api_test.php (its cleanup
  // deletes all apitest+…@example.test users and their requests).
  test('form draft with every field type is accepted by the real API', () async {
    final auth = AuthProvider(authApi: AuthApi(api), tokenStorage: storage, apiClient: api);
    await auth.register(
      RegistrationData(
        firstName: 'Live',
        lastName: 'Test',
        email: 'apitest+flutter-${DateTime.now().millisecondsSinceEpoch}@example.test',
        password: 'Sicher123',
      ),
    );

    final catalog = CatalogApi(api);
    final answers = <int, Map<int, FormAnswer>>{};
    for (final serviceId in [5, 16]) {
      answers[serviceId] = {
        for (final q in await catalog.fetchQuestions(serviceId))
          q.id: switch (q.fieldType) {
            FieldType.singleChoice => ChoiceAnswer({q.options.first.id}),
            FieldType.multiChoice => ChoiceAnswer({q.options[0].id, q.options[1].id}),
            FieldType.number => const NumberAnswer('42,5'),
            FieldType.text => const TextAnswer('EG'),
            FieldType.textarea => const TextAnswer('Zeile 1\nZeile 2'),
            FieldType.boolean => const BoolAnswer(false),
            FieldType.date => DateAnswer(DateTime(2027, 1, 15)),
          },
      };
    }

    final created = await RequestsApi(api).create(
      RequestDraft(
        serviceIds: const [5, 16],
        answers: answers,
        notes: const {5: 'Wohnzimmer'},
        street: 'Musterweg 5',
        zip: '10437',
        city: 'Berlin',
        description: 'Live-Test',
        preferredDate: DateTime.now().add(const Duration(days: 7)),
      ),
    );
    expect(created.number, matches(RegExp(r'^BR-\d{4}-\d{6}$')));
    expect(created.summary.status, RequestStatus.neu);
    final sent = answers.values.fold<int>(0, (n, m) => n + m.length);
    final stored = created.services.fold<int>(0, (n, s) => n + s.answers.length);
    expect(stored, sent);

    final values = {
      for (final s in created.services)
        for (final a in s.answers) a.fieldType: a.value,
    };
    expect(values[FieldType.number], 42.5);
    expect(values[FieldType.boolean], false);
    expect(values[FieldType.date], '2027-01-15');
    expect(values[FieldType.textarea], 'Zeile 1\nZeile 2');

    final list = await RequestsApi(api).list();
    expect(list.items.single.id, created.id);

    // Real uploads: a PNG and a minimal MP4, then download the PNG back.
    final requests = RequestsApi(api);
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
    final mp4 = Uint8List.fromList([0, 0, 0, 24, ...'ftypisom'.codeUnits, 0, 0, 2, 0, ...'isomiso2'.codeUnits, 0, 0, 0, 8, ...'free'.codeUnits]);
    MediaAttachment attach(Uint8List bytes, String name, MediaKind kind) => MediaAttachment(
          file: XFile.fromData(bytes, name: name, path: name),
          name: name,
          kind: kind,
          sizeBytes: bytes.length,
        );
    final progress = <double>[];
    final photo = await requests.uploadMedia(created.id, attach(png, 'wand.png', MediaKind.image), onProgress: progress.add);
    final video = await requests.uploadMedia(created.id, attach(mp4, 'rundgang.mp4', MediaKind.video));
    expect(photo.mimeType, 'image/png');
    expect(video.isVideo, isTrue);
    expect(progress.last, 1.0);
    // Photos are re-encoded on the server (metadata removed): still a valid 1×1 PNG, not byte-identical.
    final downloaded = await requests.downloadMedia(photo.url);
    expect(downloaded.sublist(0, 8), png.sublist(0, 8));
    expect(downloaded.length, greaterThan(40));

    // A PHP script renamed to .jpg is refused by the real server.
    try {
      await requests.uploadMedia(
        created.id,
        attach(Uint8List.fromList(utf8.encode('<?php phpinfo(); ?>')), 'foto.jpg', MediaKind.image),
      );
      fail('expected 415');
    } on ApiException catch (e) {
      expect(e.statusCode, 415);
      expect(e.message, startsWith('Dieser Dateityp wird nicht unterstützt.'));
    }

    final detail = await requests.detail(created.id);
    expect(detail.media.map((m) => m.originalName), ['wand.png', 'rundgang.mp4']);
  }, skip: skip ?? (const bool.fromEnvironment('LIVE_API_WRITE') ? null : 'set --dart-define=LIVE_API_WRITE=true to run'));

  // Writes data (apitest+… customer). Full step-7 flow against the real API,
  // so the Flutter models are checked against real responses.
  test('step 7: offer → accept → appointment → chat → invoice → PDF link', () async {
    final auth = AuthProvider(authApi: AuthApi(api), tokenStorage: storage, apiClient: api);
    await auth.register(
      RegistrationData(
        firstName: 'Live',
        lastName: 'Schritt7',
        email: 'apitest+step7-${DateTime.now().millisecondsSinceEpoch}@example.test',
        password: 'Sicher123',
      ),
    );
    final adminStorage = InMemoryTokenStorage();
    final admin = ApiClient(baseUrl: liveUrl, tokenStorage: adminStorage);
    await AuthProvider(authApi: AuthApi(admin), tokenStorage: adminStorage, apiClient: admin)
        .login(email: 'admin@brovial.de', password: 'Admin!2026');

    // Customer request (service 5, required answers only)
    final questions = await CatalogApi(api).fetchQuestions(5);
    final request = await RequestsApi(api).create(
      RequestDraft(
        serviceIds: const [5],
        answers: {
          5: {
            for (final q in questions.where((q) => q.isRequired))
              q.id: q.fieldType.isChoice ? ChoiceAnswer({q.options.first.id}) : const NumberAnswer('42,5'),
          },
        },
        street: 'Musterweg 5',
        zip: '10437',
        city: 'Berlin',
      ),
    );

    // Admin: offer with items, 5 % discount, send
    final draft = await admin.post('/admin/requests/${request.id}/offer', {
      'items': [
        {'description': 'Spachtelarbeiten Q3, Wände', 'quantity': 42.5, 'unit': 'm2', 'unit_price': 18.9, 'service_id': 5},
        {'description': 'Spachtelmasse', 'quantity': 3, 'unit': 'stueck', 'unit_price': 24.99, 'item_type': 'material'},
        {'description': 'Anfahrt', 'quantity': 1, 'unit': 'pauschal', 'unit_price': 45, 'item_type': 'sonstiges'},
      ],
      'discount_percent': 5,
    });
    final offerId = (draft['offer'] as Map<String, dynamic>)['id'] as int;
    await admin.post('/admin/offers/$offerId/send', const {});

    // Customer: offers, accept
    final offers = OffersApi(api);
    final list = await offers.list();
    expect(list.single.id, offerId);
    final offer = await offers.detail(offerId);
    expect(offer.items.map((i) => i.totalCents), [80325, 7497, 4500]);
    expect(offer.totals!.gross, 104370);
    expect(offer.canRespond, isTrue);
    final accepted = await offers.accept(offerId);
    expect(accepted.status, OfferStatus.angenommen);

    // Customer: appointment request (first Mon–Sat at least 3 days ahead, 08–12)
    var day = DateTime.now().add(const Duration(days: 3));
    if (day.weekday == DateTime.sunday) day = day.add(const Duration(days: 1));
    final appointment = await AppointmentsApi(api).request(
      requestId: request.id,
      start: DateTime(day.year, day.month, day.day, 8),
      end: DateTime(day.year, day.month, day.day, 12),
      notes: 'Live-Test',
    );
    expect(appointment.status, AppointmentStatus.angefragt);
    expect(appointment.startsAt.hour, 8);
    expect((await AppointmentsApi(api).list()).single.id, appointment.id);

    // Chat both ways
    final chat = ChatApi(api);
    final mine = await chat.send(request.id, 'Hallo aus dem Live-Test');
    expect(mine.isOwn, isTrue);
    await admin.post('/requests/${request.id}/messages', {'body': 'Antwort von BROVIAL'});
    final newer = await chat.messages(request.id, afterId: mine.id);
    expect(newer.single.senderName, 'BROVIAL');
    expect(newer.single.isOwn, isFalse);

    // Admin invoices the accepted offer; customer reads it
    final created = await admin.post('/admin/invoices', {'request_id': request.id, 'offer_id': offerId});
    final invoiceId = (created['invoice'] as Map<String, dynamic>)['id'] as int;
    final invoices = InvoicesApi(api);
    final invoice = await invoices.detail(invoiceId);
    expect(invoice.totals!.gross, 104370);
    expect(invoice.status, InvoiceStatus.offen);
    expect((await invoices.list()).single.number, invoice.number);

    // PDF through the short-lived link, without the Authorization header
    final link = await invoices.pdfLink(invoiceId);
    final pdf = await http.get(link);
    expect(pdf.statusCode, 200);
    expect(pdf.headers['content-type'], 'application/pdf');
    expect(String.fromCharCodes(pdf.bodyBytes.take(8)), '%PDF-1.4');

    // Notifications parse (offer sent, message, invoice)
    final notifications = await NotificationsApi(api).list();
    expect(notifications.items.map((n) => n.type), containsAll(['offer_sent', 'message', 'invoice_created']));
  }, skip: skip ?? (const bool.fromEnvironment('LIVE_API_WRITE') ? null : 'set --dart-define=LIVE_API_WRITE=true to run'));

  // Writes data (apitest+… customer). The admin screens' API layer against
  // real responses: dashboard, requests, customers, offer builder, status.
  test('step 8: admin dashboard, request detail, customers, offer builder, status', () async {
    final email = 'apitest+step8-${DateTime.now().millisecondsSinceEpoch}@example.test';
    await AuthProvider(authApi: AuthApi(api), tokenStorage: storage, apiClient: api).register(
      RegistrationData(firstName: 'Live', lastName: 'Schritt8', email: email, password: 'Sicher123'),
    );
    final questions = await CatalogApi(api).fetchQuestions(5);
    final request = await RequestsApi(api).create(
      RequestDraft(
        serviceIds: const [5],
        answers: {
          5: {
            for (final q in questions.where((q) => q.isRequired))
              q.id: q.fieldType.isChoice ? ChoiceAnswer({q.options.first.id}) : const NumberAnswer('42,5'),
          },
        },
        street: 'Musterweg 5',
        zip: '10437',
        city: 'Berlin',
      ),
    );

    final adminStorage = InMemoryTokenStorage();
    final adminClient = ApiClient(baseUrl: liveUrl, tokenStorage: adminStorage);
    await AuthProvider(authApi: AuthApi(adminClient), tokenStorage: adminStorage, apiClient: adminClient)
        .login(email: 'admin@brovial.de', password: 'Admin!2026');
    final admin = AdminApi(adminClient);

    // The customer API refuses the admin endpoints.
    await expectLater(AdminApi(api).dashboard(), throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 403)));

    final dashboard = await admin.dashboard();
    expect(dashboard.byStatus[RequestStatus.neu], greaterThanOrEqualTo(1));
    expect(dashboard.recentRequests.map((r) => r.id), contains(request.id));

    final page = await admin.requests(status: RequestStatus.neu, perPage: 50);
    expect(page.items.every((r) => r.status == RequestStatus.neu), isTrue);
    expect(page.items.map((r) => r.id), contains(request.id));

    final detail = await admin.request(request.id);
    expect(detail.customer!.email, email);
    expect(detail.request.services.single.service.id, 5);
    expect(detail.offers, isEmpty);

    final customers = await admin.customers(search: email);
    expect(customers.items.single.email, email);
    final customer = await admin.customer(customers.items.single.id);
    expect(customer.requests.single.id, request.id);
    expect(customer.paidCents, 0);

    // Offer builder body: create, update, send.
    final validUntil = formatApiDate(DateTime.now().add(const Duration(days: 30)));
    final body = {
      'items': [
        {'description': 'Spachtelarbeiten Q3, Wände', 'quantity': 42.5, 'unit': 'm2', 'unit_price': 18.9, 'item_type': 'leistung', 'service_id': 5},
        {'description': 'Spachtelmasse', 'quantity': 3, 'unit': 'stueck', 'unit_price': 24.99, 'item_type': 'material'},
      ],
      'discount_percent': 5,
      'valid_until': validUntil,
    };
    final draft = await admin.createOffer(request.id, body);
    expect(draft.status, OfferStatus.entwurf);
    expect(draft.totals!.subtotal, 87822);
    (body['items']! as List).add({'description': 'Anfahrt', 'quantity': 1, 'unit': 'pauschal', 'unit_price': 45, 'item_type': 'sonstiges'});
    final updated = await admin.updateOffer(draft.id, body);
    expect(updated.items.map((i) => i.totalCents), [80325, 7497, 4500]);
    expect(updated.totals!.gross, 104370);
    expect(formatApiDate(updated.validUntil!), validUntil);
    expect((await admin.offer(draft.id)).totals!.gross, 104370);

    await expectLater(
      admin.createOffer(request.id, {'items': <Object>[], 'discount_percent': 120}),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 422).having((e) => e.fieldErrors.keys, 'fields', contains('discount_percent'))),
    );

    final sent = await admin.sendOffer(draft.id);
    expect(sent.status, OfferStatus.gesendet);
    expect((await admin.request(request.id)).request.summary.status, RequestStatus.angebotErstellt);

    // Status workflow: angebot_erstellt → abgeschlossen is refused, storniert works.
    await expectLater(
      admin.setStatus(request.id, RequestStatus.abgeschlossen),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)),
    );
    final cancelled = await admin.setStatus(request.id, RequestStatus.storniert);
    expect(cancelled.request.summary.status, RequestStatus.storniert);
    expect(cancelled.offers.single.status, OfferStatus.abgelaufen);
  }, skip: skip ?? (const bool.fromEnvironment('LIVE_API_WRITE') ? null : 'set --dart-define=LIVE_API_WRITE=true to run'));

  // Writes data (apitest+… customer and employees). Calendar and employee
  // models against real responses, including the double-booking error.
  test('step 8 part 2: employees, calendar, double booking, reschedule', () async {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    await AuthProvider(authApi: AuthApi(api), tokenStorage: storage, apiClient: api).register(
      RegistrationData(firstName: 'Live', lastName: 'Kalender', email: 'apitest+cal-$stamp@example.test', password: 'Sicher123'),
    );
    final questions = await CatalogApi(api).fetchQuestions(5);
    final request = await RequestsApi(api).create(
      RequestDraft(
        serviceIds: const [5],
        answers: {
          5: {
            for (final q in questions.where((q) => q.isRequired))
              q.id: q.fieldType.isChoice ? ChoiceAnswer({q.options.first.id}) : const NumberAnswer('42,5'),
          },
        },
        street: 'Musterweg 5',
        zip: '10437',
        city: 'Berlin',
      ),
    );
    final adminStorage = InMemoryTokenStorage();
    final adminClient = ApiClient(baseUrl: liveUrl, tokenStorage: adminStorage);
    await AuthProvider(authApi: AuthApi(adminClient), tokenStorage: adminStorage, apiClient: adminClient)
        .login(email: 'admin@brovial.de', password: 'Admin!2026');
    final admin = AdminApi(adminClient);

    final employee = await admin.createEmployee({
      'first_name': 'Live',
      'last_name': 'Monteur',
      'email': 'apitest+emp-$stamp@example.test',
      'hourly_rate': 45.5,
      'calendar_color': '#1565C0',
    });
    expect(employee.hourlyRateCents, 4550);
    expect(toHexColor(employee.color), '#1565C0');
    expect((await admin.employees()).map((e) => e.id), contains(employee.id));

    var day = DateTime.now().add(const Duration(days: 20));
    day = DateTime(day.year, day.month, day.day);
    String t(int hour) => formatApiDateTime(DateTime(day.year, day.month, day.day, hour));
    final booked = await admin.createAppointment({'request_id': request.id, 'starts_at': t(8), 'ends_at': t(12), 'employee_id': employee.id});
    expect(booked.status, AppointmentStatus.bestaetigt);
    expect(booked.employeeId, employee.id);
    expect(booked.employeeColor, const Color(0xFF1565C0));
    expect(booked.customerName, 'Live Kalender');

    await expectLater(
      admin.createAppointment({'request_id': request.id, 'starts_at': t(10), 'ends_at': t(14), 'employee_id': employee.id}),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'status', 409)
          .having((e) => e.fieldErrors.keys, 'fields', contains('employee_id'))
          .having((e) => e.message, 'message', contains('Live Monteur ist zu dieser Zeit bereits eingeplant'))),
    );

    final moved = await admin.updateAppointment(booked.id, {'starts_at': t(13), 'ends_at': t(16)});
    expect(moved.startsAt.hour, 13);
    final week = await admin.appointments(from: day, to: day, employeeId: employee.id);
    expect(week.single.id, booked.id);
    expect((await admin.appointment(booked.id)).address, 'Musterweg 5, 10437 Berlin');
    expect((await admin.request(request.id)).appointments.single.id, booked.id);

    await expectLater(
      admin.setEmployeeActive(employee.id, active: false),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)),
    );
    await admin.updateAppointment(booked.id, {'status': 'abgesagt'});
    final inactive = await admin.setEmployeeActive(employee.id, active: false);
    expect(inactive.isActive, isFalse);
    final detail = await admin.employee(employee.id);
    expect(detail.employee.appointmentCount, 1);
    expect(detail.employee.canDelete, isFalse);
    await expectLater(admin.deleteEmployee(employee.id), throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 409)));
  }, skip: skip ?? (const bool.fromEnvironment('LIVE_API_WRITE') ? null : 'set --dart-define=LIVE_API_WRITE=true to run'));

  // Writes data (an "APITest …" service; Backend/tests/api_test.php deletes it).
  test('step 8 part 3a: catalog editor and admin inbox', () async {
    final adminStorage = InMemoryTokenStorage();
    final adminClient = ApiClient(baseUrl: liveUrl, tokenStorage: adminStorage);
    await AuthProvider(authApi: AuthApi(adminClient), tokenStorage: adminStorage, apiClient: adminClient)
        .login(email: 'admin@brovial.de', password: 'Admin!2026');
    final admin = AdminApi(adminClient);

    final catalog = await admin.catalog();
    expect(catalog.services.length, greaterThanOrEqualTo(16));
    expect(catalog.icons, contains('construction'));
    expect(catalog.services.firstWhere((s) => s.id == 5).questions, isEmpty, reason: 'the list has no questions');

    await expectLater(
      admin.createService({'name': 'Malerarbeiten', 'icon': 'construction'}),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 422).having((e) => e.fieldErrors['name'], 'name', contains('Malerarbeiten'))),
    );

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final service = await admin.createService({'name': 'APITest Live $stamp', 'icon': 'bathtub', 'is_active': false});
    expect(service.isActive, isFalse);
    expect(service.slug, 'apitest-live-$stamp');
    final number = await admin.createQuestion(service.id, {'label': 'Länge', 'field_type': 'number', 'unit': 'm', 'min_value': 1, 'max_value': 99.5, 'is_required': true});
    expect(number.unit, QuantityUnit.meters);
    expect(number.maxValue, 99.5);
    final choice = await admin.createQuestion(service.id, {'label': 'Art', 'field_type': 'single_choice'});
    final option = await admin.createOption(choice.id, 'Silikon (Bad & Küche)');
    expect(option.value, 'silikon_bad_kueche');
    await admin.reorderQuestions(service.id, [choice.id, number.id]);
    final detail = await admin.catalogService(service.id);
    expect(detail.questions.map((q) => q.id), [choice.id, number.id]);
    expect(detail.questions.first.options.single.label, 'Silikon (Bad & Küche)');
    expect(detail.canDelete, isTrue);
    await admin.deleteService(service.id);

    final inbox = await admin.conversations(unreadOnly: true);
    expect(inbox.items.every((c) => c.unread > 0), isTrue);
  }, skip: skip ?? (const bool.fromEnvironment('LIVE_API_WRITE') ? null : 'set --dart-define=LIVE_API_WRITE=true to run'));

  // Writes data (apitest+… customer). Invoice → paid → Stornorechnung, and a rating.
  test('step 8 part 3b: Stornorechnung and rating', () async {
    await AuthProvider(authApi: AuthApi(api), tokenStorage: storage, apiClient: api).register(
      RegistrationData(firstName: 'Live', lastName: 'Storno', email: 'apitest+storno-${DateTime.now().millisecondsSinceEpoch}@example.test', password: 'Sicher123'),
    );
    final questions = await CatalogApi(api).fetchQuestions(5);
    final request = await RequestsApi(api).create(
      RequestDraft(
        serviceIds: const [5],
        answers: {
          5: {
            for (final q in questions.where((q) => q.isRequired))
              q.id: q.fieldType.isChoice ? ChoiceAnswer({q.options.first.id}) : const NumberAnswer('42,5'),
          },
        },
        street: 'Musterweg 5',
        zip: '10437',
        city: 'Berlin',
      ),
    );
    final adminStorage = InMemoryTokenStorage();
    final adminClient = ApiClient(baseUrl: liveUrl, tokenStorage: adminStorage);
    await AuthProvider(authApi: AuthApi(adminClient), tokenStorage: adminStorage, apiClient: adminClient)
        .login(email: 'admin@brovial.de', password: 'Admin!2026');
    final admin = AdminApi(adminClient);

    final offer = await admin.createOffer(request.id, {
      'items': [
        {'description': 'Spachtelarbeiten Q3, Wände', 'quantity': 42.5, 'unit': 'm2', 'unit_price': 18.9, 'service_id': 5},
      ],
      'discount_percent': 5,
    });
    await admin.sendOffer(offer.id);
    await OffersApi(api).accept(offer.id);

    final invoice = await admin.createInvoice({'request_id': request.id, 'offer_id': offer.id});
    await admin.markInvoicePaid(invoice.id);
    final cancelled = await admin.cancelInvoice(invoice.id, reason: 'Live-Test');
    expect(cancelled.invoice.status, InvoiceStatus.storniert);
    expect(cancelled.invoice.cancelledByNumber, cancelled.storno.number);
    expect(cancelled.storno.isStorno, isTrue);
    expect(cancelled.storno.cancelsNumber, invoice.number);
    expect(cancelled.storno.grossCents, -invoice.grossCents);
    expect(cancelled.storno.items.single.quantity, -42.5);
    expect(cancelled.storno.totals!.discountAmount, -invoice.totals!.discountAmount);
    final customerView = await InvoicesApi(api).detail(cancelled.storno.id);
    expect(customerView.cancelReason, 'Live-Test');
    expect((await InvoicesApi(api).list()).map((i) => i.status), containsAll([InvoiceStatus.storniert, InvoiceStatus.storno]));

    await admin.setStatus(request.id, RequestStatus.inArbeit);
    await admin.setStatus(request.id, RequestStatus.abgeschlossen);
    expect((await RequestsApi(api).detail(request.id)).canReview, isTrue);
    final review = await RequestsApi(api).review(request.id, rating: 4, comment: 'Gut.');
    expect(review.rating, 4);
    final detail = await RequestsApi(api).detail(request.id);
    expect(detail.review!.comment, 'Gut.');
    expect(detail.canReview, isFalse);
    final reviews = await admin.reviews(rating: 4);
    expect(reviews.items.map((r) => r.requestId), contains(request.id));
    expect(reviews.summary.count, greaterThanOrEqualTo(1));
    expect((await admin.request(request.id)).review!.rating, 4);
    expect((await admin.dashboard()).reviewCount, greaterThanOrEqualTo(1));
  }, skip: skip ?? (const bool.fromEnvironment('LIVE_API_WRITE') ? null : 'set --dart-define=LIVE_API_WRITE=true to run'));

  test('server errors arrive as ApiException with German message', () async {
    try {
      await AuthApi(api).me();
      fail('expected 401');
    } on ApiException catch (e) {
      expect(e.statusCode, 401);
      expect(e.message, 'Nicht angemeldet.');
    }

    try {
      await CatalogApi(api).fetchService(9999);
      fail('expected 404');
    } on ApiException catch (e) {
      expect(e.isNotFound, isTrue);
    }
  }, skip: skip);
}
