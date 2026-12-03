import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'app_config.dart';

/// API address that can be changed **after hosting**, without a new build.
///
/// The web app reads `config.json` from the folder of its `index.html`
/// (e.g. `https://app.example.de/config.json`):
///
///     { "apiBaseUrl": "https://api.example.de/api" }
///
/// An empty or missing value, an unreachable file or an invalid URL falls back
/// to the build-time value ([AppConfig.apiBaseUrl], set with
/// `--dart-define=API_BASE_URL=...`). Android/iOS have no file next to the app,
/// so they always use the build-time value.
///
/// Debug builds (`flutter run`) ignore the file, so `web/config.json` can hold
/// the hosting address while local development keeps talking to XAMPP.
abstract final class RuntimeConfig {
  static const fileName = 'config.json';
  static const timeout = Duration(seconds: 4);

  /// The API base URL to use for this app start.
  static Future<String> apiBaseUrl({http.Client? client, Uri? pageUrl}) async {
    if ((!kIsWeb || kDebugMode) && pageUrl == null) return AppConfig.apiBaseUrl;
    final fromFile = await _loadFromFile(client ?? http.Client(), pageUrl ?? Uri.base);
    return fromFile ?? AppConfig.apiBaseUrl;
  }

  static Future<String?> _loadFromFile(http.Client client, Uri pageUrl) async {
    // Relative to index.html; the timestamp keeps browsers and proxies from
    // serving an old copy after the file was edited.
    final url = pageUrl.removeFragment().resolve(fileName).replace(queryParameters: {'v': '${DateTime.now().millisecondsSinceEpoch}'});
    try {
      final response = await client.get(url).timeout(timeout);
      if (response.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      if (json is! Map<String, dynamic>) return null;
      final value = validApiBaseUrl(json['apiBaseUrl']);
      if (value == null && (json['apiBaseUrl'] as Object? ?? '').toString().trim().isNotEmpty) {
        debugPrint('RuntimeConfig: ignoring invalid apiBaseUrl in $fileName');
      }
      return value;
    } catch (error) {
      debugPrint('RuntimeConfig: $fileName not used ($error)');
      return null;
    }
  }

  /// "https://api.example.de/api/" → "https://api.example.de/api". Only absolute
  /// http(s) URLs with a host and without query or fragment are accepted.
  static String? validApiBaseUrl(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http')) || uri.host.isEmpty || uri.hasQuery || uri.hasFragment) {
      return null;
    }
    return text.replaceFirst(RegExp(r'/+$'), '');
  }
}
