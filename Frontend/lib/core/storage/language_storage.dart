import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers the chosen app language ("de" / "en") on this device.
abstract interface class LanguageStorage {
  Future<String?> readLanguage();
  Future<void> writeLanguage(String code);
}

/// Uses the same platform storage as the login token (Keychain, Keystore,
/// localStorage on the web). The value is not secret; this simply avoids a
/// second storage package.
class SecureLanguageStorage implements LanguageStorage {
  SecureLanguageStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'brovial_language';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readLanguage() async {
    try {
      return await _storage.read(key: _key);
    } catch (error) {
      debugPrint('SecureLanguageStorage: read failed ($error)');
      return null;
    }
  }

  @override
  Future<void> writeLanguage(String code) async {
    try {
      await _storage.write(key: _key, value: code);
    } catch (error) {
      debugPrint('SecureLanguageStorage: write failed ($error)');
    }
  }
}

/// For tests.
class InMemoryLanguageStorage implements LanguageStorage {
  InMemoryLanguageStorage([this.value]);

  String? value;

  @override
  Future<String?> readLanguage() async => value;

  @override
  Future<void> writeLanguage(String code) async => value = code;
}
