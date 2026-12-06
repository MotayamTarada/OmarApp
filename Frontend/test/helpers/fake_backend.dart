import 'dart:convert';
import 'dart:typed_data';

import 'package:brovial/app.dart';
import 'package:brovial/core/api/api_client.dart';
import 'package:brovial/core/external_links.dart';
import 'package:brovial/core/formatting.dart';
import 'package:brovial/core/router/app_router.dart';
import 'package:brovial/core/storage/language_storage.dart';
import 'package:brovial/core/storage/token_storage.dart';
import 'package:brovial/features/request_form/media/media_picker_service.dart';
import 'package:brovial/providers/auth_provider.dart';
import 'package:brovial/providers/locale_provider.dart';
import 'package:brovial/providers/theme_provider.dart';
import 'package:brovial/services/postal_code_lookup.dart';
import 'package:brovial/services/auth_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

/// A real 1×1 PNG (decodable, for thumbnail tests and fake downloads).
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

String displayedServiceName(String catalogName) => switch (catalogName) {
  'Badsanierung und Sanitär' => 'Badsanierung',
  'Fassadenarbeiten und WDVS' => 'Fassadenarbeiten',
  _ => catalogName,
};

/// The 16 seeded services, in catalog order (same as Backend/DML/DML.sql).
const seededServiceNames = [
  'Elektroinstallation',
  'Fliesenarbeiten',
  'Bodenarbeiten',
  'Verputzarbeiten',
  'Spachtelarbeiten Q1–Q4',
  'Trockenbau',
  'Badsanierung und Sanitär',
  'Fassadenarbeiten und WDVS',
  'Abbrucharbeiten',
  'Estricharbeiten',
  'Türen und Fenster',
  'Gebäudereinigung',
  'Hausmeisterservice',
  'Winterdienst',
  'Gartenarbeiten',
  'Komplettsanierung',
];

const _icons = [
  'electrical_services', 'grid_on', 'layers', 'texture', 'construction',
  'view_quilt', 'bathtub', 'apartment', 'hardware', 'foundation',
  'door_front', 'cleaning_services', 'home_repair_service', 'ac_unit', 'yard',
  'home_work',
];

/// In-memory imitation of the BROVIAL PHP API with the same JSON formats.
class FakeBackend {
  static const baseUrl = 'http://api.test/api';

  /// Every request the app sent, for assertions.
  final List<http.Request> requests = [];

  /// Make GET /services fail this many times with a 500 (retry tests).
  int failServicesTimes = 0;

  /// Make every request fail like an unreachable server.
  bool offline = false;

  /// POST /requests answers with this 422 field-error map, if set.
  Map<String, String>? requestFieldErrors;

  /// Requests stored by POST /requests (newest last), as API JSON.
  final List<Map<String, Object?>> storedRequests = [];

  /// Bodies received by POST /requests.
  final List<Map<String, dynamic>> submittedRequests = [];

  /// Admin views: the requests' customer sent them without an account.
  bool guestCustomer = false;

  /// Bodies received by POST /requests/guest (sent without an account).
  final List<Map<String, dynamic>> guestRequests = [];

  /// Bodies received by POST /auth/register.
  final List<Map<String, dynamic>> registrations = [];

  /// Files received by POST /requests/{id}/media.
  final List<({int requestId, String filename})> uploads = [];

  /// Authorization header of each upload (same order as [uploads]).
  final List<String?> uploadAuth = [];

  /// Uploads with these file names are answered like the server's 415.
  final Set<String> failUploadNames = {};

  late final MockClient client = MockClient(_handle);

  /// Seeds a request so GET /requests has something to show.
  Map<String, Object?> seedRequest({String status = 'neu', bool withMedia = false}) {
    final id = storedRequests.length + 1;
    final media = <Map<String, Object?>>[
      if (withMedia) ...[
        _mediaJson(id, 1, 'wand.png', 'image', 'image/png', tinyPng.length),
        _mediaJson(id, 2, 'rundgang.mp4', 'video', 'video/mp4', 20 * 1024 * 1024),
      ],
    ];
    final request = <String, Object?>{
      'id': id,
      'request_number': 'BR-2026-${id.toString().padLeft(6, '0')}',
      'title': 'Spachtelarbeiten Q1–Q4',
      'description': 'Altbau, 3. OG.',
      'street': 'Musterweg 5',
      'zip': '10437',
      'city': 'Berlin',
      'preferred_date': '2027-01-10',
      'status': status,
      'created_at': '2026-11-27 10:15:00',
      'updated_at': '2026-11-27 10:15:00',
      'services': [
        {
          'id': 5,
          'name': seededServiceNames[4],
          'icon': 'construction',
          'note': 'Wohnzimmer',
          'answers': [
            {
              'question_id': 25, 'label': 'Qualitätsstufe', 'field_type': 'single_choice',
              'unit': null, 'unit_label': null, 'value': null,
              'options': [{'id': 52, 'label': 'Q2 – Stufe'}],
            },
            {
              'question_id': 26, 'label': 'Fläche', 'field_type': 'number',
              'unit': 'm2', 'unit_label': 'm²', 'value': 42.5, 'options': <Object>[],
            },
            {
              'question_id': 27, 'label': 'Schleifarbeiten gewünscht?', 'field_type': 'boolean',
              'unit': null, 'unit_label': null, 'value': true, 'options': <Object>[],
            },
          ],
        },
      ],
      'media': media,
    };
    storedRequests.add(request);
    return request;
  }

  static Map<String, Object?> _mediaJson(int requestId, int id, String name, String type, String mime, int size) => {
        'id': id,
        'media_type': type,
        'original_name': name,
        'mime_type': mime,
        'size_bytes': size,
        'created_at': '2026-11-27 10:16:02',
        'url': '/requests/$requestId/media/$id',
      };

  static Map<String, Object?> serviceJson(int id) => {
        'id': id,
        'name': seededServiceNames[id - 1],
        'slug': id == 15 ? 'gartenarbeiten' : 'service-$id',
        'icon': _icons[id - 1],
        'short_description': 'Kurzbeschreibung $id',
        'description': 'Beschreibung von ${seededServiceNames[id - 1]}.',
        'sort_order': id * 10,
        'question_count': questionsJson(id).length,
      };

  static Map<String, Object?> userJson(String role) => {
        'id': role == 'admin' ? 1 : 2,
        'role': role,
        'first_name': role == 'admin' ? 'BROVIAL' : 'Max',
        'last_name': role == 'admin' ? 'Admin' : 'Mustermann',
        'email': role == 'admin' ? 'admin@brovial.de' : 'kunde@brovial.de',
        'phone': null,
        'company': null,
        'street': 'Beispielweg 12',
        'zip': '10437',
        'city': 'Berlin',
        'created_at': '2026-11-26 23:19:22',
      };

  /// Service 16 (Komplettsanierung) uses all 7 field types.
  static List<Map<String, Object?>> allTypesQuestions() {
    Map<String, Object?> q(
      int id,
      String label,
      String type, {
      String category = 'allgemein',
      String? unit,
      bool required = false,
      num? min,
      num? max,
      List<String> options = const [],
      String? help,
    }) =>
        {
          'id': id, 'service_id': 16, 'label': label, 'help_text': help,
          'placeholder': null, 'field_type': type, 'category': category,
          'unit': unit, 'unit_label': unit == null ? null : {'m2': 'm²', 'm': 'm', 'stueck': 'Stück'}[unit],
          'min_value': min, 'max_value': max, 'is_required': required, 'sort_order': id,
          'options': [
            for (final (i, label) in options.indexed) {'id': id * 10 + i, 'label': label, 'value': 'o$i'},
          ],
        };
    return [
      q(161, 'Objektart', 'single_choice', required: true, options: ['Wohnung', 'Einfamilienhaus', 'Gewerbe']),
      q(162, 'Wohnfläche', 'number', category: 'menge', unit: 'm2', required: true, min: 10, max: 5000),
      q(163, 'Anzahl Räume', 'number', category: 'menge', unit: 'stueck', min: 0),
      q(164, 'Benötigte Gewerke', 'multi_choice', options: ['Elektro', 'Sanitär', 'Böden']),
      q(165, 'Ausstattungsniveau', 'single_choice', category: 'material', options: ['Standard', 'Gehoben']),
      q(166, 'Bleibt das Objekt bewohnt?', 'boolean', required: true),
      q(167, 'Gewünschter Starttermin', 'date'),
      q(168, 'Etage und Zugang', 'text'),
      q(169, 'Beschreibung des Ist-Zustands', 'textarea', help: 'Baujahr, bekannte Mängel …'),
    ];
  }

  static List<Map<String, Object?>> questionsJson(int serviceId) {
    if (serviceId == 16) return allTypesQuestions();
    if (serviceId == 5) {
      return [
        {
          'id': 25, 'service_id': 5, 'label': 'Qualitätsstufe',
          'help_text': 'Je höher die Stufe, desto glatter die Oberfläche.',
          'placeholder': null, 'field_type': 'single_choice',
          'category': 'allgemein', 'unit': null, 'unit_label': null,
          'min_value': null, 'max_value': null, 'is_required': true,
          'sort_order': 10,
          'options': [
            for (final (i, q) in ['Q1', 'Q2', 'Q3', 'Q4'].indexed)
              {'id': 51 + i, 'label': '$q – Stufe', 'value': q.toLowerCase()},
          ],
        },
        {
          'id': 26, 'service_id': 5, 'label': 'Fläche', 'help_text': null,
          'placeholder': null, 'field_type': 'number', 'category': 'menge',
          'unit': 'm2', 'unit_label': 'm²', 'min_value': 0, 'max_value': null,
          'is_required': true, 'sort_order': 20, 'options': <Object>[],
        },
        {
          'id': 27, 'service_id': 5, 'label': 'Schleifarbeiten gewünscht?',
          'help_text': null, 'placeholder': null, 'field_type': 'boolean',
          'category': 'allgemein', 'unit': null, 'unit_label': null,
          'min_value': null, 'max_value': null, 'is_required': false,
          'sort_order': 30, 'options': <Object>[],
        },
      ];
    }
    return [
      {
        'id': serviceId * 100, 'service_id': serviceId, 'label': 'Fläche',
        'help_text': null, 'placeholder': null, 'field_type': 'number',
        'category': 'menge', 'unit': 'm2', 'unit_label': 'm²',
        'min_value': 0, 'max_value': null, 'is_required': true,
        'sort_order': 10, 'options': <Object>[],
      },
      {
        'id': serviceId * 100 + 1, 'service_id': serviceId,
        'label': 'Anzahl Türen', 'help_text': null, 'placeholder': null,
        'field_type': 'number', 'category': 'menge', 'unit': 'stueck',
        'unit_label': 'Stück', 'min_value': 0, 'max_value': null,
        'is_required': false, 'sort_order': 20, 'options': <Object>[],
      },
    ];
  }

  Future<http.Response> _handle(http.Request request) async {
    requests.add(request);
    if (offline) throw http.ClientException('Connection refused', request.url);

    final path = request.url.path.replaceFirst('/api', '');
    final method = request.method;
    final auth = request.headers['Authorization'];

    final publicProjects = _handlePublicProjects(method, path, request);
    if (publicProjects != null) return publicProjects;

    if (method == 'GET' && path == '/services') {
      if (failServicesTimes > 0) {
        failServicesTimes--;
        return _error('Interner Serverfehler.', 500);
      }
      return _ok({
        'services': [for (var i = 1; i <= 16; i++) serviceJson(i)],
      });
    }

    final serviceMatch = RegExp(r'^/services/(\d+)(/questions)?$').firstMatch(path);
    if (method == 'GET' && serviceMatch != null) {
      final id = int.parse(serviceMatch.group(1)!);
      if (id < 1 || id > 16) return _error('Dienstleistung nicht gefunden.', 404);
      if (serviceMatch.group(2) != null) {
        return _ok({
          'service': {'id': id, 'name': seededServiceNames[id - 1], 'slug': 'service-$id'},
          'questions': questionsJson(id),
        });
      }
      return _ok({'service': serviceJson(id)});
    }

    if (method == 'POST' && path == '/auth/login') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final email = body['email'];
      final password = body['password'];
      if (email == 'gesperrt@example.de') {
        return _error(
          'Zu viele fehlgeschlagene Anmeldeversuche. Bitte versuchen Sie es in 10 Minute(n) erneut.',
          429,
          headers: {'retry-after': '600'},
        );
      }
      if (email == 'kunde@brovial.de' && password == 'Kunde!2026') {
        return _ok(_session('customer', 'token-customer'));
      }
      if (email == 'admin@brovial.de' && password == 'Admin!2026') {
        return _ok(_session('admin', 'token-admin'));
      }
      return _error('E-Mail oder Passwort ist falsch.', 401);
    }

    if (method == 'POST' && path == '/auth/register') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      registrations.add(body);
      if (body['email'] == 'vergeben@example.de') {
        return _error(
          'Bitte überprüfen Sie Ihre Eingaben.',
          409,
          errors: {'email': 'Diese E-Mail-Adresse ist bereits registriert.'},
        );
      }
      final user = {
        ...userJson('customer'),
        'id': 99,
        'first_name': body['first_name'],
        'last_name': body['last_name'],
        'email': body['email'],
      };
      return _ok(
        {..._session('customer', 'token-new'), 'user': user},
        status: 201,
        message: 'Registrierung erfolgreich.',
      );
    }

    if (method == 'POST' && path == '/appointments/guest-inspection') {
      appointmentBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      return _ok({}, status: 201);
    }

    if (method == 'POST' && path == '/requests/guest') {
      // Request without an account: no token needed.
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      guestRequests.add(body);
      if (requestFieldErrors != null) {
        return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: requestFieldErrors);
      }
      if (body['email'] == 'kunde@brovial.de') {
        return _error('Bitte überprüfen Sie Ihre Eingaben.', 409, errors: {
          'email': 'Diese E-Mail-Adresse ist bereits registriert. Bitte melden Sie sich an, um die Anfrage zu senden.',
        });
      }
      final stored = seedRequest();
      stored['zip'] = body['zip'];
      return _ok(
        {'request': stored, 'claim_token': 'claim-123', 'token': 'token-guest', 'token_type': 'Bearer', 'expires_in': 7200},
        status: 201,
        message: 'Anfrage erfolgreich gesendet.',
      );
    }

    if ((path == '/requests' || path.startsWith('/requests/')) && !path.endsWith('/messages')) {
      final role = switch (auth) {
        'Bearer token-customer' || 'Bearer token-new' || 'Bearer token-guest' => 'customer',
        'Bearer token-admin' => 'admin',
        _ => null,
      };
      if (role == null) return _error('Nicht angemeldet.', 401);
      if (role != 'customer') return _error('Keine Berechtigung für diese Aktion.', 403);

      if (method == 'POST' && path == '/requests') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        submittedRequests.add(body);
        if (requestFieldErrors != null) {
          return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: requestFieldErrors);
        }
        final stored = seedRequest();
        stored['title'] = [
          for (final s in body['services'] as List) seededServiceNames[((s as Map)['service_id'] as int) - 1],
        ].join(', ');
        stored['zip'] = body['zip'];
        return _ok({'request': stored}, status: 201, message: 'Anfrage erfolgreich gesendet.');
      }
      if (method == 'GET' && path == '/requests') {
        final newestFirst = storedRequests.reversed.toList();
        return _ok({
          'requests': newestFirst,
          'meta': {'page': 1, 'per_page': 20, 'total': newestFirst.length, 'total_pages': 1},
        });
      }
      final mediaMatch = RegExp(r'^/requests/(\d+)/media(?:/(\d+))?$').firstMatch(path);
      if (mediaMatch != null) {
        final requestId = int.parse(mediaMatch.group(1)!);
        final found = storedRequests.where((r) => r['id'] == requestId);
        if (found.isEmpty) return _error('Anfrage nicht gefunden.', 404);
        final media = found.first['media']! as List<Map<String, Object?>>;

        if (method == 'POST' && mediaMatch.group(2) == null) {
          final body = latin1.decode(request.bodyBytes);
          final filename = RegExp('filename="([^"]*)"').firstMatch(body)?.group(1) ?? '';
          if (failUploadNames.contains(filename)) {
            return _error(
              'Dieser Dateityp wird nicht unterstützt. Erlaubt sind Fotos (JPG, PNG, WebP) und Videos (MP4, MOV).',
              415,
            );
          }
          uploads.add((requestId: requestId, filename: filename));
          uploadAuth.add(auth);
          final isVideo = filename.endsWith('.mp4') || filename.endsWith('.mov');
          final json = _mediaJson(requestId, media.length + 1, filename, isVideo ? 'video' : 'image',
              isVideo ? 'video/mp4' : 'image/png', request.bodyBytes.length);
          media.add(json);
          return _ok({'media': json}, status: 201, message: 'Datei hochgeladen.');
        }
        if (method == 'GET' && mediaMatch.group(2) != null) {
          final mediaId = int.parse(mediaMatch.group(2)!);
          if (!media.any((m) => m['id'] == mediaId)) return _error('Datei nicht gefunden.', 404);
          return http.Response.bytes(tinyPng, 200, headers: {'content-type': 'image/png'});
        }
      }

      final reviewMatch = RegExp(r'^/requests/(\d+)/review$').firstMatch(path);
      if (method == 'POST' && reviewMatch != null) {
        return _postReview(int.parse(reviewMatch.group(1)!), jsonDecode(request.body) as Map<String, dynamic>);
      }

      final match = RegExp(r'^/requests/(\d+)$').firstMatch(path);
      if (method == 'GET' && match != null) {
        final id = int.parse(match.group(1)!);
        final found = storedRequests.where((r) => r['id'] == id);
        if (found.isEmpty) return _error('Anfrage nicht gefunden.', 404);
        return _ok({'request': found.first});
      }
    }

    final admin = _handleAdmin(method, path, request, auth);
    if (admin != null) return admin;

    final step7 = _handleStep7(method, path, request, auth);
    if (step7 != null) return step7;

    if (method == 'GET' && path == '/auth/me') {
      if (auth == 'Bearer token-customer' || auth == 'Bearer token-new') {
        return _ok({'user': userJson('customer')});
      }
      if (auth == 'Bearer token-admin') return _ok({'user': userJson('admin')});
      return _error('Sitzung abgelaufen oder ungültig. Bitte erneut anmelden.', 401);
    }

    return _error('Endpunkt nicht gefunden.', 404);
  }

  // ------------------------------------------------------------ step 7

  static const _itemsJson = [
    {'id': 1, 'position': 1, 'item_type': 'leistung', 'service_id': 5, 'description': 'Spachtelarbeiten Q3, Wände', 'quantity': 42.5, 'unit': 'm2', 'unit_price': '18.90', 'total': '803.25'},
    {'id': 2, 'position': 2, 'item_type': 'material', 'service_id': null, 'description': 'Spachtelmasse', 'quantity': 3, 'unit': 'stueck', 'unit_price': '24.99', 'total': '74.97'},
    {'id': 3, 'position': 3, 'item_type': 'sonstiges', 'service_id': null, 'description': 'Anfahrt', 'quantity': 1, 'unit': 'pauschal', 'unit_price': '45.00', 'total': '45.00'},
  ];
  static const _totalsJson = {
    'subtotal': '923.22', 'discount_percent': '5.00', 'discount_amount': '46.16', 'net_total': '877.06',
    'vat_rate': '19.00', 'vat_amount': '166.64', 'gross_total': '1043.70',
  };

  final List<Map<String, Object?>> offers = [];
  final List<Map<String, Object?>> appointments = [];
  final Map<int, List<Map<String, Object?>>> messages = {};
  final List<Map<String, Object?>> notifications = [];
  final List<Map<String, Object?>> invoices = [];

  /// Bodies of POST /offers/{id}/decline and POST /appointments.
  final List<Map<String, dynamic>> declineBodies = [];
  final List<Map<String, dynamic>> appointmentBodies = [];

  /// When set, POST /appointments answers 422 with these field errors.
  Map<String, String>? appointmentFieldErrors;

  /// When true, POST …/messages answers like the server's rate limit (429).
  bool messagesRateLimited = false;

  int _messageId = 0;

  Map<String, Object?> seedOffer({String status = 'gesendet', int requestId = 1}) {
    final id = offers.length + 1;
    final offer = <String, Object?>{
      'id': id,
      'offer_number': 'AN-2026-${id.toString().padLeft(6, '0')}',
      'request_id': requestId,
      'request_number': 'BR-2026-${requestId.toString().padLeft(6, '0')}',
      'request_title': 'Spachtelarbeiten Q1–Q4',
      'status': status,
      'valid_until': '2099-12-31',
      'notes': 'Preise inkl. Abdeckarbeiten.',
      'sent_at': '2026-11-27 10:00:00',
      'responded_at': null,
      'created_at': '2026-11-27 09:30:00',
      'items': _itemsJson,
      ..._totalsJson,
    };
    offers.add(offer);
    return offer;
  }

  Map<String, Object?> seedAppointment({
    required DateTime start,
    required DateTime end,
    String status = 'bestaetigt',
    int? requestId = 1,
  }) {
    final a = <String, Object?>{
      'id': appointments.length + 1,
      'request_id': requestId,
      'request_number': requestId == null ? null : 'BR-2026-${requestId.toString().padLeft(6, '0')}',
      'request_title': requestId == null ? null : 'Spachtelarbeiten Q1–Q4',
      'employee_name': status == 'bestaetigt' ? 'Lukas B.' : null,
      'title': requestId == null ? 'Kostenlose Besichtigung vor Ort' : 'Termin BR-2026-${requestId.toString().padLeft(6, '0')}',
      'starts_at': _dbTime(start),
      'ends_at': _dbTime(end),
      'status': status,
      'notes': null,
      'created_at': '2026-11-27 10:00:00',
      'updated_at': '2026-11-27 10:00:00',
    };
    appointments.add(a);
    return a;
  }

  Map<String, Object?> seedMessage(int requestId, String body, {bool fromCustomer = false}) {
    final m = <String, Object?>{
      'id': ++_messageId,
      'request_id': requestId,
      'sender_name': fromCustomer ? 'Max Mustermann' : 'BROVIAL',
      'from_customer': fromCustomer,
      'is_own': fromCustomer,
      'is_read': false,
      'read_at': null,
      'body': body,
      'created_at': '2026-11-27 10:${(_messageId % 60).toString().padLeft(2, '0')}:00',
    };
    messages.putIfAbsent(requestId, () => []).add(m);
    return m;
  }

  Map<String, Object?> seedNotification({required String type, required String title, String? link, bool read = false}) {
    final n = <String, Object?>{
      'id': notifications.length + 1,
      'type': type,
      'title': title,
      'body': null,
      'link': link,
      'read_at': read ? '2026-11-27 11:00:00' : null,
      'is_read': read,
      'created_at': '2026-11-27 10:00:00',
    };
    notifications.insert(0, n);
    return n;
  }

  Map<String, Object?> seedInvoice({String status = 'offen'}) {
    final id = invoices.length + 1;
    final invoice = <String, Object?>{
      'id': id,
      'invoice_number': 'RE-2026-${id.toString().padLeft(5, '0')}',
      'request_id': 1,
      'request_number': 'BR-2026-000001',
      'offer_id': 1,
      'status': status,
      'issue_date': '2026-11-27',
      'service_date': '2026-11-25',
      'due_date': '2026-12-11',
      'notes': 'Vielen Dank für Ihren Auftrag.',
      'paid_at': status == 'bezahlt' ? '2026-12-01 09:00:00' : null,
      'created_at': '2026-11-27 12:00:00',
      'pdf_url': '/invoices/$id/pdf',
      'items': _itemsJson,
      ..._totalsJson,
    };
    invoices.add(invoice);
    return invoice;
  }

  static String _dbTime(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:00';

  int _unread() => notifications.where((n) => n['is_read'] != true).length;

  http.Response? _handleStep7(String method, String path, http.Request request, String? auth) {
    final isCustomer = auth == 'Bearer token-customer' || auth == 'Bearer token-new';
    final known = isCustomer || auth == 'Bearer token-admin';
    Map<String, dynamic> body() => request.body.isEmpty ? {} : jsonDecode(request.body) as Map<String, dynamic>;
    int? idOf(String pattern) {
      final m = RegExp(pattern).firstMatch(path);
      return m == null ? null : int.parse(m.group(1)!);
    }

    final isStep7 = RegExp(r'^/(offers|appointments|notifications|invoices)(/|$)').hasMatch(path) ||
        RegExp(r'^/requests/\d+/messages$').hasMatch(path);
    if (!isStep7) return null;
    if (!known) return _error('Nicht angemeldet.', 401);
    final isAdminChat = auth == 'Bearer token-admin' &&
        (RegExp(r'^/requests/\d+/messages$').hasMatch(path) || RegExp(r'^/invoices/\d+/pdf-link$').hasMatch(path));
    if (!isCustomer && !isAdminChat && !path.startsWith('/notifications')) {
      return _error('Keine Berechtigung für diese Aktion.', 403);
    }

    // Offers
    if (method == 'GET' && path == '/offers') {
      return _ok({'offers': offers.where((o) => o['status'] != 'entwurf').toList()});
    }
    final offerId = idOf(r'^/offers/(\d+)');
    if (offerId != null) {
      final found = offers.where((o) => o['id'] == offerId && o['status'] != 'entwurf');
      if (found.isEmpty) return _error('Angebot nicht gefunden.', 404);
      final offer = found.first;
      if (method == 'GET') return _ok({'offer': offer});
      final accept = path.endsWith('/accept');
      if (offer['status'] != 'gesendet') return _error('Dieses Angebot ist nicht mehr gültig.', 409);
      if (!accept) declineBodies.add(body());
      offer['status'] = accept ? 'angenommen' : 'abgelehnt';
      offer['responded_at'] = '2026-11-27 12:00:00';
      return _ok({'offer': offer}, message: accept ? 'Angebot angenommen. Vielen Dank!' : 'Angebot abgelehnt.');
    }

    // Appointments
    if (path == '/appointments') {
      if (method == 'GET') return _ok({'appointments': appointments});
      final data = body();
      appointmentBodies.add(data);
      if (appointmentFieldErrors != null) {
        return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: appointmentFieldErrors);
      }
      final a = seedAppointment(
        start: DateTime.parse(data['starts_at'] as String),
        end: DateTime.parse(data['ends_at'] as String),
        status: 'angefragt',
        requestId: data['request_id'] as int?,
      );
      return _ok({'appointment': a}, status: 201);
    }
    final apptId = idOf(r'^/appointments/(\d+)/cancel$');
    if (apptId != null) {
      final found = appointments.where((a) => a['id'] == apptId);
      if (found.isEmpty) return _error('Termin nicht gefunden.', 404);
      found.first['status'] = 'abgesagt';
      return _ok({'appointment': found.first}, message: 'Termin abgesagt.');
    }

    // Chat
    final chatId = idOf(r'^/requests/(\d+)/messages$');
    if (chatId != null) {
      final list = messages.putIfAbsent(chatId, () => []);
      // The API marks the other side's messages read and sets is_own for the viewer.
      Map<String, Object?> view(Map<String, Object?> m) => {...m, 'is_own': isCustomer ? m['from_customer'] : m['from_customer'] != true};
      if (method == 'GET') {
        final after = int.tryParse(request.url.queryParameters['after_id'] ?? '') ?? 0;
        final fresh = list.where((m) => (m['id']! as int) > after).map(view).toList();
        for (final m in list) {
          if ((m['from_customer'] == true) != isCustomer) m['is_read'] = true;
        }
        return _ok({'messages': fresh});
      }
      if (messagesRateLimited) {
        return _error('Sie haben zu viele Nachrichten in kurzer Zeit gesendet. Bitte warten Sie einen Moment.', 429);
      }
      final text = (body()['body'] as String?)?.trim() ?? '';
      if (text.isEmpty) {
        return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: {'body': 'Dieses Feld ist ein Pflichtfeld.'});
      }
      return _ok({'message': view(seedMessage(chatId, text, fromCustomer: isCustomer))}, status: 201);
    }

    // Notifications
    if (method == 'GET' && path == '/notifications') {
      return _ok({'notifications': notifications, 'unread': _unread()});
    }
    if (path == '/notifications/read-all') {
      for (final n in notifications) {
        n['is_read'] = true;
      }
      return _ok({'marked': 0, 'unread': 0});
    }
    final notificationId = idOf(r'^/notifications/(\d+)/read$');
    if (notificationId != null) {
      final found = notifications.where((n) => n['id'] == notificationId);
      if (found.isEmpty) return _error('Benachrichtigung nicht gefunden.', 404);
      found.first['is_read'] = true;
      return _ok({'unread': _unread()});
    }

    // Invoices
    if (method == 'GET' && path == '/invoices') return _ok({'invoices': invoices});
    final invoiceId = idOf(r'^/invoices/(\d+)');
    if (invoiceId != null) {
      final found = invoices.where((i) => i['id'] == invoiceId);
      if (found.isEmpty) return _error('Rechnung nicht gefunden.', 404);
      if (path.endsWith('/pdf-link')) {
        return _ok({'url': '/invoices/$invoiceId/pdf?token=download-token', 'expires_in': 300});
      }
      return _ok({'invoice': found.first});
    }

    return _error('Endpunkt nicht gefunden.', 404);
  }

  // ------------------------------------------------------------ step 8 (admin)

  /// Bodies of POST /admin/requests/{id}/offer and PUT /admin/offers/{id}.
  final List<Map<String, dynamic>> offerBodies = [];

  /// Offer ids sent with POST /admin/offers/{id}/send.
  final List<int> sentOffers = [];

  /// Status changes received by PUT /admin/requests/{id}/status.
  final List<({int requestId, String status})> statusChanges = [];

  /// When set, offer create/update answers 422 with these field errors.
  Map<String, String>? offerFieldErrors;

  /// Dashboard figures; tests may change them before the page loads.
  Map<String, Object?> dashboard = {
    'requests': {
      'by_status': {'neu': 3, 'angebot_erstellt': 2, 'angenommen': 1, 'geplant': 1, 'in_arbeit': 2, 'abgeschlossen': 7, 'storniert': 1},
      'open': 3,
      'in_progress': 4,
    },
    'offers': {'awaiting_answer': 2, 'drafts': 1},
    'revenue': {'month_net': '1250.00', 'month_gross': '1487.50', 'year_net': '18400.50'},
    'invoices': {'open_count': 2, 'open_sum': '980.00', 'overdue_count': 1, 'overdue_sum': '357.00'},
    'appointments': {
      'next_7_days': 2,
      'requested': 1,
      'upcoming': [
        {
          'id': 1, 'title': 'Spachtelarbeiten', 'starts_at': '2026-12-01 09:00:00', 'ends_at': '2026-12-01 12:00:00',
          'status': 'bestaetigt', 'request_id': 1, 'customer_name': 'Max Mustermann', 'employee_name': 'Ali Kaya',
        },
      ],
    },
    'unread_messages': 4,
    'reviews': {'count': 12, 'average': 4.6, 'distribution': {'1': 0, '2': 0, '3': 1, '4': 3, '5': 8}},
  };

  static const _customers = [
    {
      'id': 2, 'first_name': 'Max', 'last_name': 'Mustermann', 'email': 'kunde@brovial.de', 'phone': '030 123456',
      'company': null, 'street': 'Musterweg 5', 'zip': '10437', 'city': 'Berlin', 'is_active': true,
      'created_at': '2026-10-01 08:00:00', 'request_count': 1,
    },
    {
      'id': 3, 'first_name': 'Erika', 'last_name': 'Beispiel', 'email': 'erika@example.de', 'phone': null,
      'company': 'Beispiel GmbH', 'street': null, 'zip': null, 'city': 'Potsdam', 'is_active': false,
      'created_at': '2026-09-15 08:00:00', 'request_count': 0,
    },
  ];

  static const _manualTransitions = {
    'neu': ['storniert'],
    'angebot_erstellt': ['storniert'],
    'angenommen': ['geplant', 'in_arbeit', 'storniert'],
    'geplant': ['in_arbeit', 'storniert'],
    'in_arbeit': ['abgeschlossen', 'storniert'],
  };

  Map<String, Object?> _adminRow(Map<String, Object?> r) => {
        'id': r['id'],
        'request_number': r['request_number'],
        'title': r['title'],
        'status': r['status'],
        'city': r['city'],
        'created_at': r['created_at'],
        'customer_name': 'Max Mustermann',
        'customer_is_guest': guestCustomer,
        'offer_count': offers.where((o) => o['request_id'] == r['id']).length,
        'unread_messages': 0,
        'services': [
          for (final s in (r['services']! as List).cast<Map<String, Object?>>())
            {'id': s['id'], 'name': s['name'], 'icon': s['icon']},
        ],
      };

  Map<String, Object?> _adminDetail(Map<String, Object?> r) => {
        ...r,
        'customer': {..._customers.first, 'is_guest': guestCustomer},
        'offers': [
          for (final o in offers.where((o) => o['request_id'] == r['id']))
            {
              'id': o['id'], 'offer_number': o['offer_number'], 'status': o['status'],
              'gross_total': o['gross_total'], 'valid_until': o['valid_until'], 'sent_at': o['sent_at'],
            },
        ],
        'appointments': adminAppointments.where((a) => a['request_id'] == r['id']).toList(),
        'invoices': invoices.where((i) => i['request_id'] == r['id']).map(_invoiceRow).toList(),
      };

  static String _money(int cents) => '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

  /// a / b rounded half up (a >= 0).
  static int _roundDiv(int a, int b) => (a * 2 + b) ~/ (b * 2);

  /// Builds a draft offer the way the server does (cent math, 19 % VAT).
  Map<String, Object?> _offerFromBody(int id, Map<String, Object?> request, Map<String, dynamic> body) {
    final items = <Map<String, Object?>>[];
    var subtotal = 0;
    var position = 1;
    for (final item in (body['items'] as List).cast<Map<String, dynamic>>()) {
      final q = ((item['quantity'] as num) * 100).round();
      final p = ((item['unit_price'] as num) * 100).round();
      final total = _roundDiv(q * p, 100);
      subtotal += total;
      items.add({
        'id': position,
        'position': position++,
        'item_type': item['item_type'],
        'service_id': item['service_id'],
        'description': item['description'],
        'quantity': item['quantity'],
        'unit': item['unit'],
        'unit_price': _money(p),
        'total': _money(total),
      });
    }
    final d = (((body['discount_percent'] as num?) ?? 0) * 100).round();
    final discount = _roundDiv(subtotal * d, 10000);
    final net = subtotal - discount;
    final vat = _roundDiv(net * 1900, 10000);
    return {
      'id': id,
      'offer_number': 'AN-2026-${id.toString().padLeft(6, '0')}',
      'request_id': request['id'],
      'request_number': request['request_number'],
      'request_title': request['title'],
      'status': 'entwurf',
      'valid_until': body['valid_until'],
      'notes': body['notes'],
      'sent_at': null,
      'responded_at': null,
      'created_at': '2026-11-27 11:00:00',
      'items': items,
      'subtotal': _money(subtotal),
      'discount_percent': _money(d),
      'discount_amount': _money(discount),
      'net_total': _money(net),
      'vat_rate': '19.00',
      'vat_amount': _money(vat),
      'gross_total': _money(net + vat),
    };
  }

  http.Response? _handleAdmin(String method, String path, http.Request request, String? auth) {
    if (!path.startsWith('/admin/')) return null;
    if (auth == null || !auth.startsWith('Bearer token-')) return _error('Nicht angemeldet.', 401);
    if (auth != 'Bearer token-admin') return _error('Keine Berechtigung für diese Aktion.', 403);
    Map<String, dynamic> body() => request.body.isEmpty ? {} : jsonDecode(request.body) as Map<String, dynamic>;
    RegExpMatch? match(String pattern) => RegExp(pattern).firstMatch(path);
    Map<String, Object?>? findRequest(String id) => storedRequests.where((r) => r['id'] == int.parse(id)).firstOrNull;
    Map<String, Object?>? findOffer(String id) => offers.where((o) => o['id'] == int.parse(id)).firstOrNull;
    final query = request.url.queryParameters;

    final calendar = _handleCalendar(method, path, request);
    if (calendar != null) return calendar;

    final catalog = _handleCatalog(method, path, request);
    if (catalog != null) return catalog;

    final adminProjects = _handleAdminProjects(method, path, request);
    if (adminProjects != null) return adminProjects;

    final billing = _handleBilling(method, path, request);
    if (billing != null) return billing;

    if (method == 'GET' && path == '/admin/dashboard') {
      return _ok({
        'dashboard': {...dashboard, 'recent_requests': storedRequests.reversed.take(5).map(_adminRow).toList()},
      });
    }

    if (method == 'GET' && path == '/admin/requests') {
      final status = query['status'];
      final page = int.tryParse(query['page'] ?? '') ?? 1;
      final perPage = int.tryParse(query['per_page'] ?? '') ?? 20;
      final all = storedRequests.reversed.where((r) => status == null || r['status'] == status).toList();
      final pages = all.isEmpty ? 1 : (all.length + perPage - 1) ~/ perPage;
      return _ok({
        'requests': all.skip((page - 1) * perPage).take(perPage).map(_adminRow).toList(),
        'meta': {'page': page, 'per_page': perPage, 'total': all.length, 'total_pages': pages},
      });
    }

    if (match(r'^/admin/requests/(\d+)$') case final m? when method == 'GET') {
      final r = findRequest(m.group(1)!);
      return r == null ? _error('Anfrage nicht gefunden.', 404) : _ok({'request': _adminDetail(r)});
    }

    if (match(r'^/admin/requests/(\d+)/status$') case final m? when method == 'PUT') {
      final r = findRequest(m.group(1)!);
      if (r == null) return _error('Anfrage nicht gefunden.', 404);
      final target = body()['status'] as String?;
      if (!(_manualTransitions[r['status']] ?? const <String>[]).contains(target)) {
        return _error('Dieser Statuswechsel ist nicht möglich.', 409, errors: {'status': 'Statuswechsel nicht erlaubt.'});
      }
      statusChanges.add((requestId: r['id']! as int, status: target!));
      r['status'] = target;
      return _ok({'request': _adminDetail(r)}, message: 'Status geändert.');
    }

    if (method == 'GET' && path == '/admin/customers') {
      final q = (query['search'] ?? '').toLowerCase();
      final found = _customers
          .where((c) => q.isEmpty || '${c['first_name']} ${c['last_name']} ${c['email']} ${c['city']} ${c['company']}'.toLowerCase().contains(q))
          .toList();
      return _ok({
        'customers': found,
        'meta': {'page': 1, 'per_page': 20, 'total': found.length, 'total_pages': 1},
      });
    }

    if (match(r'^/admin/customers/(\d+)$') case final m? when method == 'GET') {
      final c = _customers.where((c) => c['id'] == int.parse(m.group(1)!)).firstOrNull;
      if (c == null) return _error('Kunde nicht gefunden.', 404);
      return _ok({
        'customer': {
          ...c,
          'requests': c['id'] == 2 ? storedRequests : const <Object>[],
          'invoices': {'paid': '1190.00', 'outstanding': '357.00'},
        },
      });
    }

    if (match(r'^/admin/requests/(\d+)/offer$') case final m? when method == 'POST') {
      final r = findRequest(m.group(1)!);
      if (r == null) return _error('Anfrage nicht gefunden.', 404);
      final b = body();
      offerBodies.add(b);
      if (offerFieldErrors != null) return _error('Bitte prüfen Sie Ihre Eingaben.', 422, errors: offerFieldErrors);
      final offer = _offerFromBody(offers.length + 1, r, b);
      offers.add(offer);
      return _ok({'offer': offer}, status: 201, message: 'Angebot gespeichert.');
    }

    if (match(r'^/admin/offers/(\d+)$') case final m?) {
      final o = findOffer(m.group(1)!);
      if (o == null) return _error('Angebot nicht gefunden.', 404);
      if (method == 'GET') return _ok({'offer': o});
      if (method == 'PUT') {
        if (o['status'] != 'entwurf') return _error('Nur Entwürfe können bearbeitet werden.', 409);
        final b = body();
        offerBodies.add(b);
        if (offerFieldErrors != null) return _error('Bitte prüfen Sie Ihre Eingaben.', 422, errors: offerFieldErrors);
        final r = storedRequests.firstWhere((r) => r['id'] == o['request_id']);
        final updated = _offerFromBody(o['id']! as int, r, b);
        offers[offers.indexOf(o)] = updated;
        return _ok({'offer': updated}, message: 'Angebot gespeichert.');
      }
    }

    if (match(r'^/admin/offers/(\d+)/send$') case final m? when method == 'POST') {
      final o = findOffer(m.group(1)!);
      if (o == null) return _error('Angebot nicht gefunden.', 404);
      if (o['status'] != 'entwurf') return _error('Das Angebot wurde bereits versendet.', 409);
      sentOffers.add(o['id']! as int);
      o['status'] = 'gesendet';
      o['sent_at'] = '2026-11-27 11:05:00';
      storedRequests.where((r) => r['id'] == o['request_id']).firstOrNull?['status'] = 'angebot_erstellt';
      return _ok({'offer': o}, message: 'Angebot versendet.');
    }

    return _error('Endpunkt nicht gefunden.', 404);
  }

  // ------------------------------------------------------------ step 8 part 2 (calendar, employees)

  /// Appointments as GET /admin/appointments returns them.
  final List<Map<String, Object?>> adminAppointments = [];

  /// Bodies of POST /admin/appointments and PUT /admin/appointments/{id}.
  final List<Map<String, dynamic>> appointmentCreates = [];
  final List<({int id, Map<String, dynamic> body})> appointmentUpdates = [];

  /// Bodies of POST /admin/employees and PUT /admin/employees/{id}.
  final List<Map<String, dynamic>> employeeBodies = [];

  /// Employees as GET /admin/employees returns them.
  final List<Map<String, Object?>> employees = [
    _employeeJson(1, 'Lukas', 'Becker', 'Elektroniker', '#FFC400', hasLogin: true),
    _employeeJson(2, 'Sabine', 'Krüger', 'Fliesenlegerin', '#2E7D32'),
    _employeeJson(3, 'Ahmet', 'Yilmaz', 'Trockenbauer', '#1565C0'),
    _employeeJson(4, 'Jonas', 'Wagner', 'Hausmeister', '#6A1B9A', active: false),
  ];

  static Map<String, Object?> _employeeJson(int id, String first, String last, String position, String color, {bool active = true, bool hasLogin = false}) => {
        'id': id, 'first_name': first, 'last_name': last, 'email': '${first.toLowerCase()}@brovial.de', 'phone': '+49 171 000000$id',
        'position': position, 'hourly_rate': '50.00', 'calendar_color': color, 'is_active': active, 'has_login': hasLogin,
        'created_at': '2026-01-01 08:00:00', 'updated_at': '2026-01-01 08:00:00', 'appointment_count': 0, 'upcoming_count': 0,
      };

  static String _dt(DateTime d) =>
      '${formatApiDateTime(d).replaceFirst('T', ' ')}:00';

  /// Seeds an admin appointment (request 1, customer Max Mustermann).
  Map<String, Object?> seedAdminAppointment({
    required DateTime start,
    required DateTime end,
    String status = 'bestaetigt',
    int? employeeId,
    int requestId = 1,
    String? notes,
  }) {
    final appointment = <String, Object?>{
      'id': adminAppointments.length + 1,
      'request_id': requestId,
      'request_number': 'BR-2026-${requestId.toString().padLeft(6, '0')}',
      'request_title': 'Spachtelarbeiten Q1–Q4',
      'request_status': 'angenommen',
      'street': 'Musterweg 5', 'zip': '10437', 'city': 'Berlin',
      'customer_id': 2, 'customer_name': 'Max Mustermann', 'customer_phone': '030 123456',
      'title': 'Termin BR-2026-${requestId.toString().padLeft(6, '0')}',
      'starts_at': _dt(start), 'ends_at': _dt(end), 'status': status, 'notes': notes,
      'created_at': '2026-11-27 08:00:00', 'updated_at': '2026-11-27 08:00:00',
    };
    _assignEmployee(appointment, employeeId);
    adminAppointments.add(appointment);
    return appointment;
  }

  void _assignEmployee(Map<String, Object?> a, int? employeeId) {
    final e = employees.where((e) => e['id'] == employeeId).firstOrNull;
    a['employee_id'] = e?['id'];
    a['employee_name'] = e == null ? null : '${e['first_name']} ${(e['last_name']! as String)[0]}.';
    a['employee_color'] = e?['calendar_color'];
  }

  /// The server's double-booking rule: an open appointment of the same employee overlaps.
  http.Response? _conflict(int? employeeId, String start, String end, int ignoreId) {
    if (employeeId == null) return null;
    final s = DateTime.parse(start);
    final e = DateTime.parse(end);
    final hit = adminAppointments.where((a) =>
        a['employee_id'] == employeeId && a['id'] != ignoreId && (a['status'] == 'angefragt' || a['status'] == 'bestaetigt') &&
        DateTime.parse(a['starts_at']! as String).isBefore(e) && DateTime.parse(a['ends_at']! as String).isAfter(s)).firstOrNull;
    if (hit == null) return null;
    final emp = employees.firstWhere((x) => x['id'] == employeeId);
    return _error(
      '${emp['first_name']} ${emp['last_name']} ist zu dieser Zeit bereits eingeplant: '
      '${formatTimeRange(DateTime.parse(hit['starts_at']! as String), DateTime.parse(hit['ends_at']! as String))} (Anfrage ${hit['request_number']}). '
      'Bitte eine andere Zeit oder einen anderen Mitarbeiter wählen.',
      409,
      errors: {'employee_id': 'Zeitüberschneidung mit einem anderen Termin.'},
    );
  }

  static String? _apiTime(Object? v) {
    if (v is! String) return null;
    final m = RegExp(r'^(\d{4}-\d{2}-\d{2})T(\d{2}:\d{2})$').firstMatch(v);
    return m == null ? null : '${m.group(1)} ${m.group(2)}:00';
  }

  Map<String, Object?> _withCounts(Map<String, Object?> e) {
    final mine = adminAppointments.where((a) => a['employee_id'] == e['id']);
    final now = DateTime.now();
    return {
      ...e,
      'appointment_count': mine.length,
      'upcoming_count': mine.where((a) => (a['status'] == 'angefragt' || a['status'] == 'bestaetigt') && DateTime.parse(a['ends_at']! as String).isAfter(now)).length,
    };
  }

  http.Response? _handleCalendar(String method, String path, http.Request request) {
    Map<String, dynamic> body() => request.body.isEmpty ? {} : jsonDecode(request.body) as Map<String, dynamic>;
    RegExpMatch? match(String pattern) => RegExp(pattern).firstMatch(path);
    final query = request.url.queryParameters;

    // Appointments
    if (method == 'GET' && path == '/admin/appointments') {
      final from = DateTime.parse(query['from']!);
      final to = DateTime.parse(query['to']!).add(const Duration(days: 1));
      final employeeId = int.tryParse(query['employee_id'] ?? '');
      final list = adminAppointments.where((a) =>
          DateTime.parse(a['starts_at']! as String).isBefore(to) && DateTime.parse(a['ends_at']! as String).isAfter(from) &&
          (employeeId == null || a['employee_id'] == employeeId) && (query['cancelled'] != '0' || a['status'] != 'abgesagt')).toList()
        ..sort((a, b) => (a['starts_at']! as String).compareTo(b['starts_at']! as String));
      return _ok({'from': query['from'], 'to': query['to'], 'appointments': list});
    }
    if (method == 'POST' && path == '/admin/appointments') {
      final b = body();
      appointmentCreates.add(b);
      final start = _apiTime(b['starts_at']);
      final end = _apiTime(b['ends_at']);
      if (start == null || end == null || end.compareTo(start) <= 0) {
        return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: {'ends_at': 'Das Ende muss nach dem Beginn liegen.'});
      }
      final conflict = _conflict(b['employee_id'] as int?, start, end, 0);
      if (conflict != null) return conflict;
      final created = seedAdminAppointment(
        start: DateTime.parse(start),
        end: DateTime.parse(end),
        status: b['status'] as String? ?? 'bestaetigt',
        employeeId: b['employee_id'] as int?,
        requestId: b['request_id']! as int,
        notes: b['notes'] as String?,
      )..['title'] = b['title'] ?? 'Termin';
      return _ok({'appointment': created}, status: 201, message: 'Termin angelegt.');
    }
    if (match(r'^/admin/appointments/(\d+)$') case final m?) {
      final a = adminAppointments.where((a) => a['id'] == int.parse(m.group(1)!)).firstOrNull;
      if (a == null) return _error('Termin nicht gefunden.', 404);
      if (method == 'GET') return _ok({'appointment': a});
      if (method == 'PUT') {
        final b = body();
        appointmentUpdates.add((id: a['id']! as int, body: b));
        const allowed = {
          'angefragt': ['angefragt', 'bestaetigt', 'abgesagt'],
          'bestaetigt': ['bestaetigt', 'erledigt', 'abgesagt'],
          'abgesagt': ['abgesagt'],
          'erledigt': ['erledigt'],
        };
        final status = b['status'] as String? ?? a['status']! as String;
        if (!allowed[a['status']]!.contains(status)) {
          return _error('Statuswechsel nicht möglich.', 409, errors: {'status': 'Ungültiger Statuswechsel.'});
        }
        final start = b.containsKey('starts_at') ? _apiTime(b['starts_at']) : a['starts_at']! as String;
        final end = b.containsKey('ends_at') ? _apiTime(b['ends_at']) : a['ends_at']! as String;
        if (start == null || end == null || end.compareTo(start) <= 0) {
          return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: {'ends_at': 'Das Ende muss nach dem Beginn liegen.'});
        }
        final employeeId = b.containsKey('employee_id') ? b['employee_id'] as int? : a['employee_id'] as int?;
        if (status == 'erledigt' && a['status'] != 'erledigt' && DateTime.parse(start).isAfter(DateTime.now())) {
          return _error('Ein Termin kann erst ab seinem Beginn als erledigt markiert werden.', 409, errors: {'status': 'Termin hat noch nicht begonnen.'});
        }
        if (status == 'angefragt' || status == 'bestaetigt') {
          final conflict = _conflict(employeeId, start, end, a['id']! as int);
          if (conflict != null) return conflict;
        }
        a
          ..['starts_at'] = start
          ..['ends_at'] = end
          ..['status'] = status;
        if (b.containsKey('notes')) a['notes'] = b['notes'];
        _assignEmployee(a, employeeId);
        return _ok({'appointment': a}, message: 'Termin gespeichert.');
      }
    }

    // Employees
    if (method == 'GET' && path == '/admin/employees') {
      final filter = query['status'] ?? 'active';
      final list = employees
          .where((e) => filter == 'all' || (filter == 'active') == (e['is_active'] == true))
          .map(_withCounts)
          .toList();
      return _ok({'employees': list});
    }
    if (method == 'POST' && path == '/admin/employees') {
      final b = body();
      employeeBodies.add(b);
      if (employees.any((e) => b['email'] != null && e['email'] == b['email'])) {
        return _error('Bitte überprüfen Sie Ihre Eingaben.', 409, errors: {'email': 'Diese E-Mail-Adresse gehört bereits zu einem anderen Mitarbeiter.'});
      }
      final created = <String, Object?>{
        ..._employeeJson(employees.length + 1, b['first_name']! as String, b['last_name']! as String, '', b['calendar_color'] as String? ?? '#FFC400'),
        'position': b['position'], 'email': b['email'], 'phone': b['phone'],
        'hourly_rate': b['hourly_rate'] == null ? null : _money(((b['hourly_rate']! as num) * 100).round()),
      };
      employees.add(created);
      return _ok({'employee': _withCounts(created)}, status: 201, message: 'Mitarbeiter angelegt.');
    }
    if (match(r'^/admin/employees/(\d+)(?:/(activate|deactivate))?$') case final m?) {
      final e = employees.where((e) => e['id'] == int.parse(m.group(1)!)).firstOrNull;
      if (e == null) return _error('Mitarbeiter nicht gefunden.', 404);
      final action = m.group(2);
      if (method == 'GET' && action == null) {
        final now = DateTime.now();
        return _ok({
          'employee': {
            ..._withCounts(e),
            'upcoming': adminAppointments
                .where((a) => a['employee_id'] == e['id'] && (a['status'] == 'angefragt' || a['status'] == 'bestaetigt') && DateTime.parse(a['ends_at']! as String).isAfter(now))
                .toList(),
          },
        });
      }
      if (method == 'PUT' && action == null) {
        final b = body();
        employeeBodies.add(b);
        e
          ..['first_name'] = b['first_name']
          ..['last_name'] = b['last_name']
          ..['position'] = b['position']
          ..['email'] = b['email']
          ..['phone'] = b['phone']
          ..['calendar_color'] = b['calendar_color']
          ..['hourly_rate'] = b['hourly_rate'] == null ? null : _money(((b['hourly_rate']! as num) * 100).round());
        return _ok({'employee': _withCounts(e)}, message: 'Mitarbeiter gespeichert.');
      }
      if (method == 'POST' && action == 'deactivate') {
        final open = _withCounts(e)['upcoming_count']! as int;
        if (open > 0) {
          return _error(
            'Der Mitarbeiter hat noch ${open == 1 ? 'einen anstehenden Termin' : '$open anstehende Termine'}. Bitte die Termine zuerst einem anderen Mitarbeiter zuweisen oder absagen.',
            409,
            errors: {'is_active': 'Anstehende Termine vorhanden.'},
          );
        }
        e['is_active'] = false;
        return _ok({'employee': _withCounts(e)}, message: 'Mitarbeiter deaktiviert.');
      }
      if (method == 'POST' && action == 'activate') {
        e['is_active'] = true;
        return _ok({'employee': _withCounts(e)}, message: 'Mitarbeiter aktiviert.');
      }
      if (method == 'DELETE' && action == null) {
        if ((_withCounts(e)['appointment_count']! as int) > 0 || e['has_login'] == true) {
          return _error('Mitarbeiter mit Terminen können nicht gelöscht werden. Bitte stattdessen deaktivieren.', 409);
        }
        employees.remove(e);
        return _ok({'id': e['id']}, message: 'Mitarbeiter gelöscht.');
      }
    }
    return null;
  }

  // ------------------------------------------------------------ step 8 part 3a (catalog editor, inbox)

  static const catalogIcons = ['construction', 'grid_on', 'bathtub', 'handyman', 'yard'];

  /// Admin catalog: services with questions and options (as GET /admin/services/{id}).
  late final List<Map<String, Object?>> catalogServices = [
    _catalogService(1, 'Fliesenarbeiten', 'grid_on', requestCount: 3, questions: [
      _catalogQuestion(11, 1, 'Fläche', 'number', unit: 'm2', answers: 3, required: true),
      _catalogQuestion(12, 1, 'Fliesenart', 'single_choice', answers: 2, options: [
        _catalogOption(101, 12, 'Keramik', answers: 2),
        _catalogOption(102, 12, 'Naturstein'),
      ]),
    ]),
    _catalogService(2, 'Gartenarbeiten', 'yard'),
    _catalogService(3, 'Winterdienst', 'handyman', active: false),
  ];

  final List<({String method, String path, Map<String, dynamic> body})> catalogCalls = [];

  int _catalogId = 1000;

  static Map<String, Object?> _catalogService(int id, String name, String icon, {bool active = true, int requestCount = 0, List<Map<String, Object?>> questions = const []}) => {
        'id': id, 'name': name, 'slug': name.toLowerCase(), 'icon': icon, 'short_description': 'Kurz $name', 'description': null,
        'sort_order': id * 10, 'is_active': active, 'request_count': requestCount,
        'question_count': questions.length, 'active_question_count': questions.length, 'questions': [...questions],
      };

  static Map<String, Object?> _catalogQuestion(int id, int serviceId, String label, String type,
          {String? unit, int answers = 0, bool required = false, List<Map<String, Object?>> options = const []}) =>
      {
        'id': id, 'service_id': serviceId, 'label': label, 'help_text': null, 'placeholder': null, 'field_type': type,
        'category': 'allgemein', 'unit': unit, 'unit_label': unit == 'm2' ? 'm²' : unit, 'min_value': null, 'max_value': null,
        'is_required': required, 'sort_order': id, 'is_active': true, 'answer_count': answers, 'options': [...options],
      };

  static Map<String, Object?> _catalogOption(int id, int questionId, String label, {int answers = 0}) => {
        'id': id, 'question_id': questionId, 'label': label, 'value': label.toLowerCase(), 'sort_order': id, 'is_active': true, 'answer_count': answers,
      };

  Iterable<Map<String, Object?>> get _allQuestions =>
      catalogServices.expand((s) => (s['questions']! as List).cast<Map<String, Object?>>());

  Iterable<Map<String, Object?>> get _allOptions => _allQuestions.expand((q) => (q['options']! as List).cast<Map<String, Object?>>());

  http.Response _painting(String field) => _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: {field: 'Malerarbeiten und Streichen bietet BROVIAL nicht an.'});

  static final _paintingWords = RegExp('maler|streich', caseSensitive: false);

  void _reorder(List<Map<String, Object?>> list, List<Object?> ids) {
    final byId = {for (final e in list) e['id']: e};
    list
      ..clear()
      ..addAll([for (final id in ids) byId[id]!]);
    for (final (i, e) in list.indexed) {
      e['sort_order'] = (i + 1) * 10;
    }
  }

  http.Response? _handleCatalog(String method, String path, http.Request request) {
    Map<String, dynamic> body() => request.body.isEmpty ? {} : jsonDecode(request.body) as Map<String, dynamic>;
    RegExpMatch? match(String pattern) => RegExp(pattern).firstMatch(path);
    final isCatalog = RegExp(r'^/admin/(services|questions|options|conversations)').hasMatch(path);
    if (!isCatalog) return null;
    if (method != 'GET') catalogCalls.add((method: method, path: path, body: body()));

    // Inbox
    if (method == 'GET' && path == '/admin/conversations') {
      final unreadOnly = request.url.queryParameters['filter'] == 'unread';
      final rows = <Map<String, Object?>>[];
      for (final MapEntry(key: requestId, value: list) in messages.entries) {
        if (list.isEmpty) continue;
        final last = list.last;
        final unread = list.where((m) => m['from_customer'] == true && m['is_read'] != true).length;
        if (unreadOnly && unread == 0) continue;
        rows.add({
          'request_id': requestId, 'request_number': 'BR-2026-${requestId.toString().padLeft(6, '0')}', 'title': 'Spachtelarbeiten Q1–Q4',
          'status': 'angenommen', 'customer_name': 'Max Mustermann', 'last_message_id': last['id'], 'last_body': last['body'],
          'last_message_at': last['created_at'], 'last_from_customer': last['from_customer'], 'unread': unread,
        });
      }
      rows.sort((a, b) => (b['last_message_id']! as int).compareTo(a['last_message_id']! as int));
      final total = messages.values.expand((l) => l).where((m) => m['from_customer'] == true && m['is_read'] != true).length;
      return _ok({'conversations': rows, 'unread_total': total});
    }

    // Services
    if (method == 'GET' && path == '/admin/services') {
      return _ok({'services': [for (final s in catalogServices) {...s}..remove('questions')], 'icons': catalogIcons});
    }
    if (method == 'POST' && path == '/admin/services') {
      final b = body();
      for (final f in ['name', 'slug', 'short_description', 'description']) {
        if (b[f] is String && _paintingWords.hasMatch(b[f] as String)) return _painting(f);
      }
      final created = _catalogService(++_catalogId, b['name']! as String, b['icon']! as String, active: b['is_active'] == true)
        ..['short_description'] = b['short_description']
        ..['description'] = b['description']
        ..['sort_order'] = 999;
      catalogServices.add(created);
      return _ok({'service': created}, status: 201, message: 'Dienstleistung angelegt.');
    }
    if (method == 'PUT' && path == '/admin/services/order') {
      _reorder(catalogServices, body()['ids']! as List);
      return _ok({'services': catalogServices});
    }
    if (match(r'^/admin/services/(\d+)(?:/(activate|deactivate|questions|questions/order))?$') case final m?) {
      final s = catalogServices.where((s) => s['id'] == int.parse(m.group(1)!)).firstOrNull;
      if (s == null) return _error('Dienstleistung nicht gefunden.', 404);
      final questions = (s['questions']! as List).cast<Map<String, Object?>>();
      switch ((method, m.group(2))) {
        case ('GET', null):
          return _ok({'service': s});
        case ('PUT', null):
          final b = body();
          for (final f in ['name', 'short_description', 'description']) {
            if (b[f] is String && _paintingWords.hasMatch(b[f] as String)) return _painting(f);
          }
          s.addAll({'name': b['name'], 'icon': b['icon'], 'short_description': b['short_description'], 'description': b['description']});
          return _ok({'service': s}, message: 'Dienstleistung gespeichert.');
        case ('DELETE', null):
          if ((s['request_count']! as int) > 0) {
            return _error('Diese Dienstleistung wird in Anfragen verwendet und kann deshalb nicht gelöscht werden. Bitte stattdessen deaktivieren.', 409);
          }
          catalogServices.remove(s);
          return _ok({'id': s['id']});
        case ('POST', 'activate' || 'deactivate'):
          s['is_active'] = m.group(2) == 'activate';
          return _ok({'service': s});
        case ('POST', 'questions'):
          final b = body();
          if (b['label'] is String && _paintingWords.hasMatch(b['label'] as String)) return _painting('label');
          if (b['unit'] != null && b['field_type'] != 'number') {
            return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: {'unit': 'Eine Einheit gibt es nur bei Zahlenfeldern.'});
          }
          final q = _catalogQuestion(++_catalogId, s['id']! as int, b['label']! as String, b['field_type']! as String, unit: b['unit'] as String?, required: b['is_required'] == true)
            ..addAll({'help_text': b['help_text'], 'placeholder': b['placeholder'], 'category': b['category'], 'min_value': b['min_value'], 'max_value': b['max_value']});
          questions.add(q);
          s['question_count'] = questions.length;
          return _ok({'question': q}, status: 201);
        case ('PUT', 'questions/order'):
          _reorder(questions, body()['ids']! as List);
          return _ok({'service': s});
      }
    }

    // Questions
    if (match(r'^/admin/questions/(\d+)(?:/(activate|deactivate|options|options/order))?$') case final m?) {
      final q = _allQuestions.where((q) => q['id'] == int.parse(m.group(1)!)).firstOrNull;
      if (q == null) return _error('Frage nicht gefunden.', 404);
      final options = (q['options']! as List).cast<Map<String, Object?>>();
      switch ((method, m.group(2))) {
        case ('PUT', null):
          final b = body();
          if (b['field_type'] != q['field_type'] && (q['answer_count']! as int) > 0) {
            return _error('Der Feldtyp kann nicht mehr geändert werden, weil die Frage bereits beantwortet wurde.', 409, errors: {'field_type': 'Frage wurde bereits beantwortet.'});
          }
          if (b['label'] is String && _paintingWords.hasMatch(b['label'] as String)) return _painting('label');
          q.addAll({...b, 'unit_label': b['unit'] == 'm2' ? 'm²' : b['unit']});
          return _ok({'question': q});
        case ('DELETE', null):
          if ((q['answer_count']! as int) > 0) return _error('Diese Frage wird in Anfragen verwendet und kann deshalb nicht gelöscht werden.', 409);
          for (final s in catalogServices) {
            (s['questions']! as List).remove(q);
          }
          return _ok({'id': q['id']});
        case ('POST', 'activate' || 'deactivate'):
          q['is_active'] = m.group(2) == 'activate';
          return _ok({'question': q});
        case ('POST', 'options'):
          final label = body()['label'] as String? ?? '';
          if (_paintingWords.hasMatch(label)) return _painting('label');
          final o = _catalogOption(++_catalogId, q['id']! as int, label);
          options.add(o);
          return _ok({'option': o}, status: 201);
        case ('PUT', 'options/order'):
          _reorder(options, body()['ids']! as List);
          return _ok({'question': q});
      }
    }

    // Options
    if (match(r'^/admin/options/(\d+)(?:/(activate|deactivate))?$') case final m?) {
      final o = _allOptions.where((o) => o['id'] == int.parse(m.group(1)!)).firstOrNull;
      if (o == null) return _error('Antwortoption nicht gefunden.', 404);
      switch ((method, m.group(2))) {
        case ('PUT', null):
          final label = body()['label'] as String? ?? '';
          if (_paintingWords.hasMatch(label)) return _painting('label');
          o['label'] = label;
          return _ok({'option': o});
        case ('DELETE', null):
          if ((o['answer_count']! as int) > 0) return _error('Diese Antwortoption wird in Anfragen verwendet.', 409);
          for (final q in _allQuestions) {
            (q['options']! as List).remove(o);
          }
          return _ok({'id': o['id']});
        case ('POST', 'activate' || 'deactivate'):
          o['is_active'] = m.group(2) == 'activate';
          return _ok({'option': o});
      }
    }
    return _error('Endpunkt nicht gefunden.', 404);
  }

  // ------------------------------------------------------------ step 8 part 3b (invoices, storno, reviews)

  /// Bodies of POST /admin/invoices and POST /admin/invoices/{id}/cancel.
  final List<Map<String, dynamic>> invoiceCreates = [];
  final List<({int id, Map<String, dynamic> body})> invoiceCancels = [];
  final List<int> invoicesPaid = [];

  /// Reviews as GET /admin/reviews returns them; POST /requests/{id}/review bodies.
  final List<Map<String, Object?>> reviews = [];
  final List<({int requestId, Map<String, dynamic> body})> reviewBodies = [];

  String _negate(Object? decimal) {
    final s = decimal! as String;
    return s.startsWith('-') ? s.substring(1) : '-$s';
  }

  Map<String, Object?> _invoiceRow(Map<String, Object?> i) => {
        ...i,
        'customer_name': 'Max Mustermann',
        'cancels_number': invoices.where((o) => o['id'] == i['cancels_invoice_id']).firstOrNull?['invoice_number'],
        'cancelled_by_id': invoices.where((o) => o['cancels_invoice_id'] == i['id']).firstOrNull?['id'],
        'cancelled_by_number': invoices.where((o) => o['cancels_invoice_id'] == i['id']).firstOrNull?['invoice_number'],
      };

  Map<String, Object?> _reviewSummary() {
    final distribution = {for (var s = 1; s <= 5; s++) '$s': reviews.where((r) => r['rating'] == s).length};
    final count = reviews.length;
    final sum = reviews.fold<int>(0, (a, r) => a + (r['rating']! as int));
    return {'count': count, 'average': count == 0 ? null : (sum / count * 10).round() / 10, 'distribution': distribution};
  }

  Map<String, Object?> seedReview({int requestId = 1, int rating = 5, String? comment}) {
    final review = <String, Object?>{
      'id': reviews.length + 1, 'request_id': requestId, 'request_number': 'BR-2026-${requestId.toString().padLeft(6, '0')}',
      'request_title': 'Spachtelarbeiten Q1–Q4', 'rating': rating, 'comment': comment, 'customer_name': 'Max Mustermann',
      'created_at': '2026-11-28 10:00:00',
    };
    reviews.add(review);
    return review;
  }

  http.Response? _handleBilling(String method, String path, http.Request request) {
    Map<String, dynamic> body() => request.body.isEmpty ? {} : jsonDecode(request.body) as Map<String, dynamic>;
    RegExpMatch? match(String pattern) => RegExp(pattern).firstMatch(path);
    final query = request.url.queryParameters;

    if (method == 'GET' && path == '/admin/invoices') {
      final status = query['status'];
      final list = invoices.reversed.where((i) => status == null || i['status'] == status).map(_invoiceRow).toList();
      return _ok({'invoices': list, 'meta': {'page': 1, 'per_page': 20, 'total': list.length, 'total_pages': 1}});
    }
    if (method == 'POST' && path == '/admin/invoices') {
      final b = body();
      invoiceCreates.add(b);
      final created = seedInvoice()
        ..['request_id'] = b['request_id']
        ..['offer_id'] = b['offer_id']
        ..['issue_date'] = b['issue_date']
        ..['service_date'] = b['service_date']
        ..['due_date'] = b['due_date']
        ..['notes'] = b['notes'];
      if (b['items'] != null) {
        created['items'] = [
          for (final (n, item) in (b['items'] as List).cast<Map<String, dynamic>>().indexed)
            {
              'id': n + 1, 'position': n + 1, 'item_type': item['item_type'], 'service_id': item['service_id'], 'description': item['description'],
              'quantity': item['quantity'], 'unit': item['unit'], 'unit_price': _money(((item['unit_price'] as num) * 100).round()),
              'total': _money(((item['quantity'] as num) * (item['unit_price'] as num) * 100).round()),
            },
        ];
      }
      return _ok({'invoice': _invoiceRow(created)}, status: 201, message: 'Rechnung erstellt.');
    }
    if (match(r'^/admin/invoices/(\d+)(?:/(paid|cancel))?$') case final m?) {
      final i = invoices.where((i) => i['id'] == int.parse(m.group(1)!)).firstOrNull;
      if (i == null) return _error('Rechnung nicht gefunden.', 404);
      switch ((method, m.group(2))) {
        case ('GET', null):
          return _ok({'invoice': _invoiceRow(i)});
        case ('POST', 'paid'):
          if (i['status'] != 'offen' && i['status'] != 'ueberfaellig') return _error('Die Rechnung kann in diesem Status nicht geändert werden.', 409);
          invoicesPaid.add(i['id']! as int);
          i
            ..['status'] = 'bezahlt'
            ..['paid_at'] = '2026-11-28 09:00:00';
          return _ok({'invoice': _invoiceRow(i)});
        case ('POST', 'cancel'):
          final b = body();
          invoiceCancels.add((id: i['id']! as int, body: b));
          if (!const ['offen', 'ueberfaellig', 'bezahlt'].contains(i['status'])) {
            return _error('Die Rechnung ist bereits storniert.', 409);
          }
          final storno = seedInvoice(status: 'storno')
            ..['cancels_invoice_id'] = i['id']
            ..['offer_id'] = null
            ..['cancel_reason'] = b['reason']
            ..['items'] = [
              for (final item in (i['items']! as List).cast<Map<String, Object?>>())
                {...item, 'quantity': -(item['quantity']! as num), 'total': _negate(item['total'])},
            ];
          for (final k in ['subtotal', 'discount_amount', 'net_total', 'vat_amount', 'gross_total']) {
            storno[k] = _negate(i[k]);
          }
          i['status'] = 'storniert';
          return _ok({'invoice': _invoiceRow(i), 'storno': _invoiceRow(storno)}, status: 201, message: 'Rechnung storniert.');
      }
    }

    if (method == 'GET' && path == '/admin/reviews') {
      final rating = int.tryParse(query['rating'] ?? '');
      final list = reviews.reversed.where((r) => rating == null || r['rating'] == rating).toList();
      return _ok({'reviews': list, 'summary': _reviewSummary(), 'meta': {'page': 1, 'per_page': 20, 'total': list.length, 'total_pages': 1}});
    }
    return null;
  }

  /// POST /requests/{id}/review (customer).
  http.Response _postReview(int requestId, Map<String, dynamic> b) {
    reviewBodies.add((requestId: requestId, body: b));
    final r = storedRequests.where((r) => r['id'] == requestId).firstOrNull;
    if (r == null) return _error('Anfrage nicht gefunden.', 404);
    if (r['status'] != 'abgeschlossen') return _error('Eine Bewertung ist erst nach Abschluss des Auftrags möglich.', 409);
    if (r['review'] != null) return _error('Sie haben diesen Auftrag bereits bewertet.', 409);
    final rating = b['rating'];
    if (rating is! int || rating < 1 || rating > 5) {
      return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: {'rating': 'Bitte 1 bis 5 Sterne vergeben.'});
    }
    final review = {'id': reviews.length + 1, 'request_id': requestId, 'rating': rating, 'comment': b['comment'], 'created_at': '2026-11-28 10:00:00'};
    r
      ..['review'] = review
      ..['can_review'] = false;
    return _ok({'review': review}, status: 201, message: 'Vielen Dank für Ihre Bewertung!');
  }

  // ------------------------------------------------------------ portfolio (references)

  /// Projects as GET /admin/projects returns them (incl. drafts).
  final List<Map<String, Object?>> projects = [];

  /// Admin calls (method, path, body) and uploaded photo file names.
  final List<({String method, String path, Map<String, dynamic> body})> projectCalls = [];
  final List<String> projectUploads = [];

  /// Photo requests (path incl. query), to check thumbnails vs. full photos.
  final List<String> imageRequests = [];

  int _projectImageId = 100;

  Map<String, Object?> seedProject({String title = 'Bad komplett saniert', bool published = true, int images = 2, int? serviceId = 7, String? city = 'Berlin'}) {
    final id = projects.length + 1;
    final project = <String, Object?>{
      'id': id, 'title': title, 'description': 'Fliesen bis zur Decke, neue Dusche.', 'service_id': serviceId,
      'service_name': serviceId == null ? null : 'Badsanierung und Sanitär', 'service_icon': serviceId == null ? null : 'bathtub',
      'city': city, 'completed_on': '2026-05-12', 'is_published': published, 'sort_order': id * 10,
      'images': [for (var i = 0; i < images; i++) _projectImage(id, caption: i == 0 ? 'Vorher' : null)],
    };
    projects.add(project);
    return project;
  }

  Map<String, Object?> _projectImage(int projectId, {String? caption}) {
    final id = ++_projectImageId;
    return {
      'id': id, 'width': 1920, 'height': 1280, 'caption': caption,
      'url': '/projects/$projectId/images/$id', 'thumb_url': '/projects/$projectId/images/$id?size=thumb',
    };
  }

  List<Map<String, Object?>> _imagesOf(Map<String, Object?> p) => (p['images']! as List).cast<Map<String, Object?>>();

  /// Public endpoints (no login): published projects and their photos.
  http.Response? _handlePublicProjects(String method, String path, http.Request request) {
    if (method != 'GET' || !path.startsWith('/projects')) return null;
    final isAdmin = request.headers['Authorization'] == 'Bearer token-admin';
    if (path == '/projects') {
      final service = int.tryParse(request.url.queryParameters['service_id'] ?? '');
      return _ok({'projects': projects.where((p) => p['is_published'] == true && (service == null || p['service_id'] == service)).toList()});
    }
    if (RegExp(r'^/projects/(\d+)$').firstMatch(path) case final m?) {
      final p = projects.where((p) => p['id'] == int.parse(m.group(1)!) && p['is_published'] == true).firstOrNull;
      return p == null ? _error('Referenz nicht gefunden.', 404) : _ok({'project': p});
    }
    if (RegExp(r'^/projects/(\d+)/images/(\d+)$').firstMatch(path) case final m?) {
      final p = projects.where((p) => p['id'] == int.parse(m.group(1)!)).firstOrNull;
      final known = p != null && _imagesOf(p).any((i) => i['id'] == int.parse(m.group(2)!));
      if (!known || (p['is_published'] != true && !isAdmin)) return _error('Foto nicht gefunden.', 404);
      imageRequests.add(request.url.query.isEmpty ? path : '$path?${request.url.query}');
      return http.Response.bytes(tinyPng, 200, headers: {'content-type': 'image/png'});
    }
    return null;
  }

  /// Admin endpoints (called inside the admin handler, after the role check).
  http.Response? _handleAdminProjects(String method, String path, http.Request request) {
    if (!path.startsWith('/admin/projects')) return null;
    final isMultipart = request.headers['content-type']?.startsWith('multipart/') ?? false;
    final body = isMultipart || request.body.isEmpty ? <String, dynamic>{} : jsonDecode(request.body) as Map<String, dynamic>;
    if (method != 'GET') projectCalls.add((method: method, path: path, body: body));
    Map<String, Object?>? find(String id) => projects.where((p) => p['id'] == int.parse(id)).firstOrNull;

    if (method == 'GET' && path == '/admin/projects') return _ok({'projects': projects, 'max_images': 20});
    if (method == 'POST' && path == '/admin/projects') {
      if ((body['title'] as String? ?? '').toLowerCase().contains('streich')) {
        return _error('Bitte überprüfen Sie Ihre Eingaben.', 422, errors: {'title': 'Malerarbeiten und Streichen bietet BROVIAL nicht an.'});
      }
      final created = seedProject(title: body['title'] as String, published: false, images: 0, serviceId: body['service_id'] as int?, city: body['city'] as String?)
        ..['description'] = body['description']
        ..['completed_on'] = body['completed_on'];
      return _ok({'project': created}, status: 201);
    }
    if (method == 'PUT' && path == '/admin/projects/order') {
      final ids = (body['ids'] as List).cast<int>();
      projects.sort((a, b) => ids.indexOf(a['id']! as int).compareTo(ids.indexOf(b['id']! as int)));
      return _ok({'projects': projects});
    }
    if (RegExp(r'^/admin/projects/(\d+)(?:/(publish|unpublish|images|images/order))?$').firstMatch(path) case final m?) {
      final p = find(m.group(1)!);
      if (p == null) return _error('Referenz nicht gefunden.', 404);
      switch ((method, m.group(2))) {
        case ('GET', null):
          return _ok({'project': p});
        case ('PUT', null):
          p.addAll({...body, 'service_name': body['service_id'] == null ? null : 'Badsanierung und Sanitär'});
          return _ok({'project': p});
        case ('DELETE', null):
          projects.remove(p);
          return _ok({'id': p['id']});
        case ('POST', 'publish'):
          if (_imagesOf(p).isEmpty) return _error('Bitte zuerst mindestens ein Foto hochladen.', 409, errors: {'images': 'Mindestens ein Foto nötig.'});
          p['is_published'] = true;
          return _ok({'project': p});
        case ('POST', 'unpublish'):
          p['is_published'] = false;
          return _ok({'project': p});
        case ('POST', 'images'):
          final name = RegExp('filename="([^"]*)"').firstMatch(request.body)?.group(1) ?? '';
          projectUploads.add(name);
          if (failUploadNames.contains(name)) return _error('Bitte ein Foto als JPG, PNG oder WebP hochladen.', 415);
          final image = _projectImage(p['id']! as int);
          _imagesOf(p).add(image);
          return _ok({'image': image}, status: 201);
        case ('PUT', 'images/order'):
          final ids = (body['ids'] as List).cast<int>();
          _imagesOf(p).sort((a, b) => ids.indexOf(a['id']! as int).compareTo(ids.indexOf(b['id']! as int)));
          return _ok({'project': p});
      }
    }
    if (RegExp(r'^/admin/projects/(\d+)/images/(\d+)$').firstMatch(path) case final m?) {
      final p = find(m.group(1)!);
      final image = p == null ? null : _imagesOf(p).where((i) => i['id'] == int.parse(m.group(2)!)).firstOrNull;
      if (p == null || image == null) return _error('Foto nicht gefunden.', 404);
      if (method == 'PUT') {
        image['caption'] = body['caption'];
        return _ok({'image': image});
      }
      if (method == 'DELETE') {
        _imagesOf(p).remove(image);
        if (_imagesOf(p).isEmpty) p['is_published'] = false;
        return _ok({'project': p});
      }
    }
    return _error('Endpunkt nicht gefunden.', 404);
  }

  Map<String, Object?> _session(String role, String token) => {
        'user': userJson(role),
        'token': token,
        'token_type': 'Bearer',
        'expires_in': 28800,
        'expires_at': 1795739400,
      };

  http.Response _ok(Object data, {int status = 200, String message = 'OK'}) =>
      _json({'success': true, 'message': message, 'data': data}, status);

  http.Response _error(
    String message,
    int status, {
    Map<String, String>? errors,
    Map<String, String> headers = const {},
  }) =>
      _json(
        {
          'success': false,
          'message': message,
          'code': status,
          'errors': ?errors,
        },
        status,
        headers,
      );

  http.Response _json(Object body, int status, [Map<String, String> headers = const {}]) =>
      http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8', ...headers},
      );
}

/// Records URLs instead of opening a browser.
class RecordingLinks implements ExternalLinks {
  final List<Uri> opened = [];

  /// False = like a device without a matching app (e.g. no mail app).
  bool canOpen = true;

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return canOpen;
  }
}

/// Hands out prepared files instead of opening a platform picker.
class FakeMediaPicker implements MediaPickerService {
  /// Returned by the next [pickMedia] call.
  List<XFile> nextPick = const [];
  XFile? nextPhoto;
  int pickCalls = 0;

  @override
  bool supportsCamera = false;

  @override
  Future<List<XFile>> pickMedia({required int limit}) async {
    pickCalls++;
    return nextPick;
  }

  @override
  Future<List<XFile>> pickImages({required int limit}) async {
    pickCalls++;
    return nextPick;
  }

  @override
  Future<XFile?> takePhoto() async => nextPhoto;

  /// A fake file of [size] bytes (only a few real bytes are allocated).
  /// On non-web platforms XFile takes its name from the path, so set both.
  static XFile file(String name, {required int size, String? mimeType}) =>
      XFile.fromData(Uint8List(8), name: name, path: name, mimeType: mimeType, length: size);
}

/// Everything a widget test needs to drive the real app against [FakeBackend].
class TestApp {
  TestApp(this.backend, this.storage, this.auth, this.picker, this.links);

  final FakeBackend backend;
  final InMemoryTokenStorage storage;
  final AuthProvider auth;
  final FakeMediaPicker picker;
  final RecordingLinks links;
}

const phoneSize = Size(390, 844);
const tabletSize = Size(820, 1180);
const desktopSize = Size(1440, 900);

/// Starts the real [BrovialApp] with fake HTTP and in-memory token storage.
Future<TestApp> pumpBrovialApp(
  WidgetTester tester, {
  Size size = desktopSize,
  String initialLocation = '/',
  String? storedToken,
  FakeBackend? backend,
  FakeMediaPicker? picker,
  RecordingLinks? links,
  LanguageStorage? languageStorage,
  ThemeModeProvider? themeProvider,
  PostalCodeLookup? postalCodeLookup,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  // Lazy page groups: load all of them once per test file, outside the fake
  // clock. In `flutter test` a deferred library first requested in a later
  // test never finishes loading; in the browser each group loads normally.
  await tester.runAsync(() => Future.wait([adminPages.load(), customerPages.load(), requestFormPages.load(), legalPages.load()]));

  final fake = backend ?? FakeBackend();
  final mediaPicker = picker ?? FakeMediaPicker();
  final recordedLinks = links ?? RecordingLinks();
  final storage = InMemoryTokenStorage(storedToken);
  final api = ApiClient(
    baseUrl: FakeBackend.baseUrl,
    tokenStorage: storage,
    httpClient: fake.client,
  );
  final auth = AuthProvider(
    authApi: AuthApi(api),
    tokenStorage: storage,
    apiClient: api,
  );
  await auth.restore();
  final locale = LocaleProvider(languageStorage ?? InMemoryLanguageStorage());
  await locale.restore();

  await tester.pumpWidget(
    BrovialApp(
      // New key: a second pump in the same test must start a fresh app
      // (new router + providers), not reuse the previous app's state.
      key: UniqueKey(),
      auth: auth,
      api: api,
      mediaPicker: mediaPicker,
      links: recordedLinks,
      initialLocation: initialLocation,
      localeProvider: locale,
      themeProvider: themeProvider,
      postalCodeLookup: postalCodeLookup ?? (_) async => const <String>[],
    ),
  );
  await tester.pumpAndSettle();
  return TestApp(fake, storage, auth, mediaPicker, recordedLinks);
}
