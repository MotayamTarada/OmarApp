import 'package:brovial/core/api/api_client.dart';
import 'package:brovial/core/api/api_exception.dart';
import 'package:brovial/core/storage/token_storage.dart';
import 'package:brovial/models/user.dart';
import 'package:brovial/providers/auth_provider.dart';
import 'package:brovial/services/auth_api.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_backend.dart';

void main() {
  late FakeBackend backend;
  late ApiClient api;

  (AuthProvider, InMemoryTokenStorage) build([String? token]) {
    final storage = InMemoryTokenStorage(token);
    api = ApiClient(
      baseUrl: FakeBackend.baseUrl,
      tokenStorage: storage,
      httpClient: backend.client,
    );
    final auth = AuthProvider(authApi: AuthApi(api), tokenStorage: storage, apiClient: api);
    return (auth, storage);
  }

  setUp(() => backend = FakeBackend());

  test('restore without stored token: logged out, no request', () async {
    final (auth, _) = build();
    await auth.restore();
    expect(auth.status, AuthStatus.unauthenticated);
    expect(backend.requests, isEmpty);
  });

  test('restore with valid token: logged in via /auth/me', () async {
    final (auth, _) = build('token-customer');
    await auth.restore();
    expect(auth.isAuthenticated, isTrue);
    expect(auth.user?.email, 'kunde@brovial.de');
  });

  test('restore with rejected token: token deleted, no expiry message', () async {
    final (auth, storage) = build('expired');
    await auth.restore();
    expect(auth.status, AuthStatus.unauthenticated);
    expect(await storage.readToken(), isNull);
    expect(auth.takeSessionExpired(), isFalse);
  });

  test('restore while server is down: logged out but token kept', () async {
    backend.offline = true;
    final (auth, storage) = build('token-customer');
    await auth.restore();
    expect(auth.status, AuthStatus.unauthenticated);
    expect(await storage.readToken(), 'token-customer');
  });

  test('login stores the JWT and notifies listeners', () async {
    final (auth, storage) = build();
    var notified = 0;
    auth.addListener(() => notified++);

    final user = await auth.login(email: 'admin@brovial.de', password: 'Admin!2026');

    expect(user.role, UserRole.admin);
    expect(auth.isAdmin, isTrue);
    expect(await storage.readToken(), 'token-admin');
    expect(notified, greaterThan(0));
  });

  test('failed login throws and stores nothing', () async {
    final (auth, storage) = build();
    await expectLater(
      auth.login(email: 'kunde@brovial.de', password: 'falsch'),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
    );
    expect(auth.isAuthenticated, isFalse);
    expect(await storage.readToken(), isNull);
  });

  test('register stores the JWT', () async {
    final (auth, storage) = build();
    await auth.register(
      const RegistrationData(
        firstName: 'Erika',
        lastName: 'Musterfrau',
        email: 'erika@example.de',
        password: 'Sicher123',
      ),
    );
    expect(auth.user?.firstName, 'Erika');
    expect(await storage.readToken(), 'token-new');
  });

  test('logout deletes the token', () async {
    final (auth, storage) = build();
    await auth.login(email: 'kunde@brovial.de', password: 'Kunde!2026');
    await auth.logout();
    expect(auth.isAuthenticated, isFalse);
    expect(auth.user, isNull);
    expect(await storage.readToken(), isNull);
  });

  test('401 during a session logs out and flags session expiry once', () async {
    final (auth, storage) = build();
    await auth.login(email: 'kunde@brovial.de', password: 'Kunde!2026');
    await storage.writeToken('expired'); // server no longer accepts the token

    await expectLater(api.get('/auth/me'), throwsA(isA<ApiException>()));
    await Future<void>.delayed(Duration.zero);

    expect(auth.isAuthenticated, isFalse);
    expect(await storage.readToken(), isNull);
    expect(auth.takeSessionExpired(), isTrue);
    expect(auth.takeSessionExpired(), isFalse);
  });
}
