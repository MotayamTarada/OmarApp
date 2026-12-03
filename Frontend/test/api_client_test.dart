import 'dart:async';

import 'package:brovial/core/api/api_client.dart';
import 'package:brovial/core/api/api_exception.dart';
import 'package:brovial/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/fake_backend.dart';

void main() {
  late FakeBackend backend;
  late InMemoryTokenStorage storage;
  late ApiClient api;

  setUp(() {
    backend = FakeBackend();
    storage = InMemoryTokenStorage();
    api = ApiClient(
      baseUrl: '${FakeBackend.baseUrl}/', // trailing slash is trimmed
      tokenStorage: storage,
      httpClient: backend.client,
    );
  });

  test('success response returns the data object', () async {
    final data = await api.get('/services');
    expect(data['services'], hasLength(16));
    expect(backend.requests.single.url.toString(), 'http://api.test/api/services');
    expect(backend.requests.single.headers['Accept'], 'application/json');
  });

  test('sends no Authorization header without a token', () async {
    await api.get('/services');
    expect(backend.requests.single.headers.containsKey('Authorization'), isFalse);
  });

  test('sends the stored JWT as Bearer token', () async {
    await storage.writeToken('token-customer');
    final data = await api.get('/auth/me');
    expect(backend.requests.single.headers['Authorization'], 'Bearer token-customer');
    expect((data['user'] as Map)['email'], 'kunde@brovial.de');
  });

  test('POST sends a JSON body', () async {
    await api.post('/auth/login', {'email': 'kunde@brovial.de', 'password': 'Kunde!2026'});
    final request = backend.requests.single;
    expect(request.method, 'POST');
    expect(request.headers['Content-Type'], startsWith('application/json'));
    expect(request.body, contains('"email":"kunde@brovial.de"'));
  });

  test('error response becomes ApiException with server message and code', () async {
    final error = await _capture(() => api.post('/auth/login', {'email': 'x@y.de', 'password': 'falsch'}));
    expect(error.kind, ApiErrorKind.server);
    expect(error.statusCode, 401);
    expect(error.isUnauthorized, isTrue);
    expect(error.message, 'E-Mail oder Passwort ist falsch.');
  });

  test('422/409 field errors are parsed', () async {
    final error = await _capture(
      () => api.post('/auth/register', {'email': 'vergeben@example.de'}),
    );
    expect(error.statusCode, 409);
    expect(error.fieldErrors, {'email': 'Diese E-Mail-Adresse ist bereits registriert.'});
  });

  test('429 exposes Retry-After', () async {
    final error = await _capture(
      () => api.post('/auth/login', {'email': 'gesperrt@example.de', 'password': 'x'}),
    );
    expect(error.statusCode, 429);
    expect(error.retryAfter, const Duration(minutes: 10));
  });

  test('404 for unknown service', () async {
    final error = await _capture(() => api.get('/services/999'));
    expect(error.isNotFound, isTrue);
    expect(error.message, 'Dienstleistung nicht gefunden.');
  });

  test('401 on a request with token triggers onUnauthorized', () async {
    var calls = 0;
    api.onUnauthorized = () => calls++;
    await storage.writeToken('expired');
    await _capture(() => api.get('/auth/me'));
    expect(calls, 1);
  });

  test('401 without token (wrong login) does not trigger onUnauthorized', () async {
    var calls = 0;
    api.onUnauthorized = () => calls++;
    await _capture(() => api.post('/auth/login', {'email': 'a@b.de', 'password': 'x'}));
    expect(calls, 0);
  });

  test('unreachable server becomes ApiErrorKind.network', () async {
    backend.offline = true;
    final error = await _capture(() => api.get('/services'));
    expect(error.kind, ApiErrorKind.network);
  });

  test('non-JSON body becomes ApiErrorKind.invalidResponse', () async {
    final client = ApiClient(
      baseUrl: FakeBackend.baseUrl,
      tokenStorage: storage,
      httpClient: MockClient((_) async => http.Response('<html>Fatal error</html>', 500)),
    );
    final error = await _capture(() => client.get('/services'));
    expect(error.kind, ApiErrorKind.invalidResponse);
    expect(error.statusCode, 500);
  });

  test('slow server becomes ApiErrorKind.timeout', () async {
    final never = Completer<http.Response>();
    final client = ApiClient(
      baseUrl: FakeBackend.baseUrl,
      tokenStorage: storage,
      httpClient: MockClient((_) => never.future),
      timeout: const Duration(milliseconds: 50),
    );
    final error = await _capture(() => client.get('/services'));
    expect(error.kind, ApiErrorKind.timeout);
  });

  test('uploadFile sends one multipart file with the JWT and reports progress', () async {
    backend.seedRequest();
    await storage.writeToken('token-customer');
    final progress = <double>[];

    final data = await api.uploadFile(
      '/requests/1/media',
      field: 'file',
      filename: 'wand.png',
      content: Stream.value(tinyPng),
      length: tinyPng.length,
      onProgress: progress.add,
    );

    expect((data['media'] as Map)['original_name'], 'wand.png');
    final request = backend.requests.single;
    expect(request.method, 'POST');
    expect(request.headers['Authorization'], 'Bearer token-customer');
    expect(request.headers['content-type'], startsWith('multipart/form-data; boundary='));
    expect(String.fromCharCodes(request.bodyBytes), contains('name="file"; filename="wand.png"'));
    expect(progress.last, 1.0);
  });

  test('upload rejected by the server carries its German message', () async {
    backend
      ..seedRequest()
      ..failUploadNames.add('shell.jpg');
    await storage.writeToken('token-customer');
    final error = await _capture(
      () => api.uploadFile('/requests/1/media', field: 'file', filename: 'shell.jpg', content: Stream.value(tinyPng), length: tinyPng.length),
    );
    expect(error.statusCode, 415);
    expect(error.message, startsWith('Dieser Dateityp wird nicht unterstützt.'));
  });

  test('getBytes returns the raw file; errors stay ApiExceptions', () async {
    backend.seedRequest(withMedia: true);
    await storage.writeToken('token-customer');
    expect(await api.getBytes('/requests/1/media/1'), tinyPng);

    final missing = await _capture(() => api.getBytes('/requests/1/media/99'));
    expect(missing.isNotFound, isTrue);

    await storage.writeToken('expired');
    final unauthorized = await _capture(() => api.getBytes('/requests/1/media/1'));
    expect(unauthorized.statusCode, 401);
  });

  test('UTF-8 is decoded correctly', () async {
    final data = await api.get('/services');
    final names = (data['services'] as List).map((s) => (s as Map)['name']);
    expect(names, contains('Spachtelarbeiten Q1–Q4'));
    expect(names, contains('Türen und Fenster'));
  });
}

Future<ApiException> _capture(Future<Object?> Function() call) async {
  try {
    await call();
  } on ApiException catch (e) {
    return e;
  }
  fail('Expected ApiException');
}
