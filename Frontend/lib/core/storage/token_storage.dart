import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the JWT access token.
abstract interface class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();
}

/// Stores the token with flutter_secure_storage:
/// iOS Keychain, Android encrypted storage, Web WebCrypto-encrypted localStorage.
///
/// On the web, storage only works on https or localhost, and any script running
/// on the same origin can read localStorage. Keep the token lifetime short.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _key = 'brovial_access_token';

  final FlutterSecureStorage _storage;

  // The token is read on every API call; keep it in memory after the first read.
  String? _cached;
  bool _loaded = false;

  @override
  Future<String?> readToken() async {
    if (_loaded) return _cached;
    try {
      _cached = await _storage.read(key: _key);
    } catch (error) {
      // Unreadable storage (e.g. Android keys lost after a restore): start
      // logged out instead of crashing, and clear the broken entry.
      debugPrint('SecureTokenStorage: read failed, clearing token ($error)');
      _cached = null;
      await _tryDelete();
    }
    _loaded = true;
    return _cached;
  }

  @override
  Future<void> writeToken(String token) async {
    await _storage.write(key: _key, value: token);
    _cached = token;
    _loaded = true;
  }

  @override
  Future<void> deleteToken() async {
    _cached = null;
    _loaded = true;
    await _tryDelete();
  }

  Future<void> _tryDelete() async {
    try {
      await _storage.delete(key: _key);
    } catch (error) {
      debugPrint('SecureTokenStorage: delete failed ($error)');
    }
  }
}

/// Non-persistent storage for tests.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this._token]);

  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async => _token = token;

  @override
  Future<void> deleteToken() async => _token = null;
}
