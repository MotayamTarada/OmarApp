/// Typed readers for API JSON. They throw [FormatException] with the field
/// name when the API sends something unexpected, instead of a cast error.
library;

int readInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException('Expected int for "$key", got $value');
}

String readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Expected string for "$key", got $value');
}

String? readStringOrNull(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null || value is String) return value as String?;
  throw FormatException('Expected string or null for "$key", got $value');
}

double? readDoubleOrNull(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) {
    final parsed = double.tryParse(value);
    if (parsed != null) return parsed;
  }
  throw FormatException('Expected number or null for "$key", got $value');
}

bool readBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is bool) return value;
  if (value == 1 || value == '1') return true;
  if (value == 0 || value == '0') return false;
  throw FormatException('Expected bool for "$key", got $value');
}

Map<String, dynamic> readObject(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is Map<String, dynamic>) return value;
  throw FormatException('Expected object for "$key", got $value');
}

List<Map<String, dynamic>> readObjectList(
  Map<String, dynamic> json,
  String key,
) {
  final value = json[key];
  if (value is List && value.every((e) => e is Map<String, dynamic>)) {
    return value.cast<Map<String, dynamic>>();
  }
  throw FormatException('Expected list of objects for "$key"');
}

/// "2026-11-27 10:15:00" (server local time) → DateTime.
DateTime readDateTime(Map<String, dynamic> json, String key) {
  final value = readString(json, key);
  final parsed = DateTime.tryParse(value.replaceFirst(' ', 'T'));
  if (parsed == null) throw FormatException('Expected date-time for "$key", got $value');
  return parsed;
}

DateTime? readDateTimeOrNull(Map<String, dynamic> json, String key) =>
    json[key] == null ? null : readDateTime(json, key);

/// "2026-12-31" → DateTime (date only), or null.
DateTime? readDateOrNull(Map<String, dynamic> json, String key) {
  final value = readStringOrNull(json, key);
  if (value == null) return null;
  final parsed = DateTime.tryParse(value);
  if (parsed == null) throw FormatException('Expected date for "$key", got $value');
  return parsed;
}

/// Money / percentages arrive as decimal strings ("1043.70") → hundredths (104370).
int readCents(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && RegExp(r'^-?\d+(\.\d{1,2})?$').hasMatch(value)) {
    final negative = value.startsWith('-');
    final parts = value.replaceFirst('-', '').split('.');
    final cents = int.parse(parts[0]) * 100 + (parts.length > 1 ? int.parse(parts[1].padRight(2, '0')) : 0);
    return negative ? -cents : cents;
  }
  if (value is num) return (value * 100).round();
  throw FormatException('Expected decimal string for "$key", got $value');
}
