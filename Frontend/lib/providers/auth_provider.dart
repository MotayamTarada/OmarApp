import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';
import '../core/api/api_exception.dart';
import '../core/config/app_config.dart';
import '../core/storage/token_storage.dart';
import '../models/user.dart';
import '../services/auth_api.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Login state. The router listens to it for redirects.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this._authApi,
    required this._tokenStorage,
    required ApiClient apiClient,
  }) {
    apiClient.onUnauthorized = _onUnauthorized;
  }

  final AuthApi _authApi;
  final TokenStorage _tokenStorage;

  AuthStatus _status = AuthStatus.unknown;
  User? _user;
  bool _sessionExpired = false;

  AuthStatus get status => _status;
  User? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isCustomer => _user?.role == UserRole.customer;

  /// At app start: if a token is stored, check it with GET /auth/me.
  /// An invalid token (401) is deleted. If the server is unreachable the
  /// token is kept for the next start, but the app starts logged out.
  Future<void> restore() async {
    final token = await _tokenStorage.readToken();
    if (token == null) {
      _set(AuthStatus.unauthenticated, null);
      return;
    }
    try {
      final user = await _authApi.me().timeout(AppConfig.sessionRestoreTimeout);
      _set(AuthStatus.authenticated, user);
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _tokenStorage.deleteToken();
      _set(AuthStatus.unauthenticated, null);
    } catch (_) {
      // Timeout or unexpected response: never block app start.
      _set(AuthStatus.unauthenticated, null);
    }
  }

  /// Throws [ApiException] (e.g. 401 wrong password, 429 locked, 422 invalid).
  Future<User> login({required String email, required String password}) async {
    final session = await _authApi.login(email: email, password: password);
    return _start(session);
  }

  /// Throws [ApiException] (e.g. 409 email taken, 422 invalid).
  Future<User> register(RegistrationData data) async {
    final session = await _authApi.register(data);
    return _start(session);
  }

  Future<void> logout() async {
    await _tokenStorage.deleteToken();
    _set(AuthStatus.unauthenticated, null);
  }

  /// True once after the API rejected the stored token; reading resets it.
  bool takeSessionExpired() {
    final expired = _sessionExpired;
    _sessionExpired = false;
    return expired;
  }

  Future<User> _start(AuthSession session) async {
    await _tokenStorage.writeToken(session.token);
    _sessionExpired = false;
    _set(AuthStatus.authenticated, session.user);
    return session.user;
  }

  void _onUnauthorized() {
    if (_status != AuthStatus.authenticated) return;
    _sessionExpired = true;
    unawaited(logout());
  }

  void _set(AuthStatus status, User? user) {
    _status = status;
    _user = user;
    notifyListeners();
  }
}
