import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Remembers the chosen appearance ("system" / "light" / "dark") on this device.
abstract interface class ThemeStorage {
  Future<String?> readThemeMode();
  Future<void> writeThemeMode(String mode);
}

/// Same platform storage as the language choice (not secret, no extra package).
class SecureThemeStorage implements ThemeStorage {
  SecureThemeStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'brovial_theme_mode';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readThemeMode() async {
    try {
      return await _storage.read(key: _key);
    } catch (error) {
      debugPrint('SecureThemeStorage: read failed ($error)');
      return null;
    }
  }

  @override
  Future<void> writeThemeMode(String mode) async {
    try {
      await _storage.write(key: _key, value: mode);
    } catch (error) {
      debugPrint('SecureThemeStorage: write failed ($error)');
    }
  }
}

/// For tests.
class InMemoryThemeStorage implements ThemeStorage {
  InMemoryThemeStorage([this.value]);

  String? value;

  @override
  Future<String?> readThemeMode() async => value;

  @override
  Future<void> writeThemeMode(String mode) async => value = mode;
}
