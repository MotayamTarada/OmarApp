import 'dart:convert';

import 'package:http/http.dart' as http;

typedef PostalCodeLookup = Future<List<String>> Function(String postalCode);

/// Looks up German localities without sending any other address information.
Future<List<String>> lookupGermanPostalCode(String postalCode) async {
  if (!RegExp(r'^\d{5}$').hasMatch(postalCode)) return const [];
  final url = Uri.https('openplzapi.org', '/de/Localities', {
    'postalCode': postalCode,
    'pageSize': '50',
  });
  final response = await http.get(url).timeout(const Duration(seconds: 5));
  if (response.statusCode != 200) {
    throw http.ClientException('Postal code lookup failed', url);
  }
  final rows = jsonDecode(utf8.decode(response.bodyBytes));
  if (rows is! List) throw const FormatException('Expected a list of localities');
  return {
    for (final row in rows)
      if (row case {'postalCode': final String code, 'name': final String name}
          when code == postalCode && name.trim().isNotEmpty)
        name.trim(),
  }.toList();
}
