import '../core/api/api_client.dart';
import '../models/json_read.dart';
import '../models/user.dart';

/// /auth endpoints.
class AuthApi {
  const AuthApi(this._api);

  final ApiClient _api;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.post('/auth/login', {
      'email': email.trim(),
      'password': password,
    });
    return AuthSession.fromJson(data);
  }

  Future<AuthSession> register(RegistrationData registration) async {
    final data = await _api.post('/auth/register', registration.toJson());
    return AuthSession.fromJson(data);
  }

  Future<User> me() async {
    final data = await _api.get('/auth/me');
    return User.fromJson(readObject(data, 'user'));
  }
}
