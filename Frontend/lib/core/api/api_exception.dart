import '../l10n/app_localizations.dart';

enum ApiErrorKind {
  /// Server could not be reached (offline, DNS, CORS, connection refused).
  network,

  /// No answer within [AppConfig.apiTimeout].
  timeout,

  /// The API answered with an error ({"success":false,"message","code"}).
  server,

  /// The answer was not the expected JSON format.
  invalidResponse,
}

class ApiException implements Exception {
  const ApiException({
    required this.kind,
    this.statusCode,
    this.message,
    this.fieldErrors = const {},
    this.retryAfter,
  });

  final ApiErrorKind kind;
  final int? statusCode;

  /// German message from the API, if it sent one.
  final String? message;

  /// Per-field validation messages from the API ("errors"), for 422 / 409.
  final Map<String, String> fieldErrors;

  /// From the Retry-After header on 429.
  final Duration? retryAfter;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  @override
  String toString() => 'ApiException($kind, status: $statusCode, $message)';
}

/// User-facing German text for any error thrown by the API layer.
String describeError(AppLocalizations l10n, Object error) {
  if (error is ApiException) {
    switch (error.kind) {
      case ApiErrorKind.network:
        return l10n.errorNetwork;
      case ApiErrorKind.timeout:
        return l10n.errorTimeout;
      case ApiErrorKind.server:
        final message = error.message;
        if (message != null && message.isNotEmpty) return message;
        return l10n.errorUnknown;
      case ApiErrorKind.invalidResponse:
        return l10n.errorUnknown;
    }
  }
  return l10n.errorUnknown;
}
