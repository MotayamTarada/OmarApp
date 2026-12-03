import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

/// JSON client for the BROVIAL PHP API.
///
/// Success responses look like {"success":true,"message":"...","data":{...}}
/// and return `data`. Every failure is thrown as [ApiException].
class ApiClient {
  ApiClient({
    String baseUrl = AppConfig.apiBaseUrl,
    required this._tokenStorage,
    http.Client? httpClient,
    this._timeout = AppConfig.apiTimeout,
  })  : baseUrl = baseUrl.endsWith('/')
            ? baseUrl.substring(0, baseUrl.length - 1)
            : baseUrl,
        _http = httpClient ?? http.Client();

  final String baseUrl;
  final TokenStorage _tokenStorage;
  final http.Client _http;
  final Duration _timeout;

  /// Called when a request that carried a token gets 401: the session is no
  /// longer valid (expired, user deactivated). The auth layer logs out.
  void Function()? onUnauthorized;

  Future<Map<String, dynamic>> get(String path) => _send('GET', path);

  Future<Map<String, dynamic>> post(String path, Map<String, Object?> body) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> put(String path, Map<String, Object?> body) =>
      _send('PUT', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  /// Uploads one file as multipart/form-data in [field] and returns `data`.
  /// [bearerToken] is sent instead of the stored login (guest uploads).
  /// [onProgress] gets 0.0–1.0 as the file is read into the request.
  Future<Map<String, dynamic>> uploadFile(
    String path, {
    required String field,
    required String filename,
    required Stream<List<int>> content,
    required int length,
    void Function(double progress)? onProgress,
    String? bearerToken,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
    await _authorize(request, bearerToken: bearerToken);
    var sent = 0;
    final counted = content.map((chunk) {
      sent += chunk.length;
      if (length > 0) onProgress?.call((sent / length).clamp(0.0, 1.0));
      return chunk;
    });
    request.files.add(http.MultipartFile(field, counted, length, filename: filename));

    final response = await _execute(request, AppConfig.uploadTimeout);
    return _dataOrThrow(response, hadToken: request.headers.containsKey('Authorization'));
  }

  /// Raw bytes of a protected file (e.g. a request photo). Errors as for JSON calls.
  Future<Uint8List> getBytes(String path) async {
    final request = http.Request('GET', Uri.parse('$baseUrl$path'));
    await _authorize(request);
    final response = await _execute(request, _timeout);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.bodyBytes;
    }
    _dataOrThrow(response, hadToken: request.headers.containsKey('Authorization'));
    throw ApiException(kind: ApiErrorKind.invalidResponse, statusCode: response.statusCode);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    await _authorize(request);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final response = await _execute(request, _timeout);
    return _dataOrThrow(response, hadToken: request.headers.containsKey('Authorization'));
  }

  /// [bearerToken] replaces the stored login token (guest photo uploads).
  Future<void> _authorize(http.BaseRequest request, {String? bearerToken}) async {
    request.headers['Accept'] = 'application/json';
    final token = bearerToken ?? await _tokenStorage.readToken();
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
  }

  Future<http.Response> _execute(http.BaseRequest request, Duration timeout) async {
    try {
      final streamed = await _http.send(request).timeout(timeout);
      return await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(kind: ApiErrorKind.timeout);
    } on http.ClientException {
      // Also covers SocketException on mobile and blocked CORS on the web.
      throw const ApiException(kind: ApiErrorKind.network);
    }
  }

  Map<String, dynamic> _dataOrThrow(http.Response response, {required bool hadToken}) {
    final json = _decode(response);
    final ok = response.statusCode >= 200 && response.statusCode < 300;

    if (ok && json['success'] == true) {
      final data = json['data'];
      return data is Map<String, dynamic> ? data : <String, dynamic>{};
    }

    if (response.statusCode == 401 && hadToken) {
      onUnauthorized?.call();
    }

    final message = json['message'];
    throw ApiException(
      kind: ApiErrorKind.server,
      statusCode: response.statusCode,
      message: message is String ? message : null,
      fieldErrors: _fieldErrors(json['errors']),
      retryAfter: _retryAfter(response.headers['retry-after']),
    );
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Falls through to invalidResponse.
    }
    throw ApiException(
      kind: ApiErrorKind.invalidResponse,
      statusCode: response.statusCode,
    );
  }

  static Map<String, String> _fieldErrors(Object? raw) {
    if (raw is! Map<String, dynamic>) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.value is String) entry.key: entry.value as String,
    };
  }

  static Duration? _retryAfter(String? header) {
    final seconds = int.tryParse(header ?? '');
    return seconds == null ? null : Duration(seconds: seconds);
  }
}
