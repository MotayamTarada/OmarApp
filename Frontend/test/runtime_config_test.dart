import 'dart:convert';
import 'dart:io';

import 'package:brovial/core/config/app_config.dart';
import 'package:brovial/core/config/runtime_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final page = Uri.parse('https://app.example.de/brovial/#/admin/termine');

  Future<(String, List<Uri>)> load(http.Response Function(http.Request) answer) async {
    final requested = <Uri>[];
    final client = MockClient((r) async {
      requested.add(r.url);
      return answer(r);
    });
    final url = await RuntimeConfig.apiBaseUrl(client: client, pageUrl: page);
    return (url, requested);
  }

  http.Response json(Object body, [int status = 200]) => http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  test('config.json next to index.html sets the API address', () async {
    final (url, requested) = await load((_) => json({'apiBaseUrl': 'https://api.neuer-host.de/api/'}));
    expect(url, 'https://api.neuer-host.de/api', reason: 'trailing slash removed');
    expect(requested.single.path, '/brovial/config.json', reason: 'relative to index.html, not to the #/route');
    expect(requested.single.host, 'app.example.de');
    expect(requested.single.queryParameters['v'], isNotEmpty, reason: 'cache buster');
  });

  test('empty value, missing file, bad JSON or an invalid URL fall back to the build value', () async {
    final answers = <http.Response Function(http.Request)>[
      (_) => json({'apiBaseUrl': ''}),
      (_) => json({'other': 1}),
      (_) => http.Response('not found', 404),
      (_) => http.Response('{kaputt', 200),
      (_) => json(['https://x.de/api']),
      (_) => json({'apiBaseUrl': 'ftp://x.de/api'}),
      (_) => json({'apiBaseUrl': '/api'}),
      (_) => json({'apiBaseUrl': 'javascript:alert(1)'}),
      (_) => json({'apiBaseUrl': 'https://x.de/api?debug=1'}),
      (_) => json({'apiBaseUrl': 42}),
      (_) => throw http.ClientException('offline'),
    ];
    for (final (i, answer) in answers.indexed) {
      final (url, _) = await load(answer);
      expect(url, AppConfig.apiBaseUrl, reason: 'case $i');
    }
  });

  test('accepted URL forms', () {
    expect(RuntimeConfig.validApiBaseUrl(' http://localhost:8080/OmarApp/Backend/api '), 'http://localhost:8080/OmarApp/Backend/api');
    expect(RuntimeConfig.validApiBaseUrl('https://example.de/Backend/api//'), 'https://example.de/Backend/api');
    expect(RuntimeConfig.validApiBaseUrl('https://'), isNull);
    expect(RuntimeConfig.validApiBaseUrl(null), isNull);
  });

  test('outside the web (Android/iOS, tests) the build value is used without a request', () async {
    expect(await RuntimeConfig.apiBaseUrl(client: MockClient((_) async => fail('no request expected'))), AppConfig.apiBaseUrl);
  });

  test('the shipped web/config.json is valid JSON with an empty or usable apiBaseUrl', () {
    final shipped = jsonDecode(File('web/config.json').readAsStringSync()) as Map<String, dynamic>;
    final value = shipped['apiBaseUrl'] as String;
    expect(value.isEmpty || RuntimeConfig.validApiBaseUrl(value) == value, isTrue, reason: value);
  });
}
