import 'package:brovial/core/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? redirect(String location, {bool loggedIn = false, bool admin = false}) =>
      authRedirect(loggedIn: loggedIn, isAdmin: admin, uri: Uri.parse(location));

  group('logged out', () {
    test('public pages stay public', () {
      for (final path in ['/', '/leistungen', '/leistungen/5', '/login', '/registrieren']) {
        expect(redirect(path), isNull, reason: path);
      }
    });

    test('protected pages redirect to login with return path', () {
      for (final path in AppRoutes.protectedPaths) {
        expect(
          redirect(path),
          AppRoutes.loginWithReturn(path),
          reason: path,
        );
      }
    });

    test('return path keeps the query string', () {
      final target = redirect('/rechnungen?status=offen')!;
      final uri = Uri.parse(target);
      expect(uri.path, '/login');
      expect(uri.queryParameters['from'], '/rechnungen?status=offen');
    });

    test('guests may open the request form (login is its last step)', () {
      expect(redirect('/anfrage'), isNull);
      expect(redirect('/anfrage?leistung=5'), isNull);
      expect(redirect('/anfrage?senden=1'), isNull);
      expect(redirect('/anfragen'), isNotNull, reason: 'own requests still need a login');
    });

    test('a path that only starts with a protected word is not protected', () {
      expect(redirect('/kontoauszug'), isNull);
    });
  });

  group('logged in', () {
    test('login/register pages send back to "from" or home', () {
      expect(redirect('/login', loggedIn: true), '/');
      expect(redirect('/registrieren', loggedIn: true), '/');
      expect(redirect('/login?from=%2Fanfrage%3Fleistung%3D5', loggedIn: true), '/anfrage?leistung=5');
    });

    test('protected pages are allowed', () {
      expect(redirect('/konto', loggedIn: true), isNull);
      expect(redirect('/anfrage', loggedIn: true), isNull);
    });

    test('admin area needs the admin role', () {
      expect(redirect('/admin', loggedIn: true), '/');
      expect(redirect('/admin', loggedIn: true, admin: true), isNull);
    });
  });

  group('safeReturnPath blocks open redirects', () {
    test('accepts in-app paths', () {
      expect(safeReturnPath('/konto'), '/konto');
      expect(safeReturnPath('/anfrage?leistung=3'), '/anfrage?leistung=3');
    });

    test('rejects external and odd targets', () {
      for (final bad in [
        null,
        '',
        'https://evil.example',
        '//evil.example/path',
        r'/\evil.example',
        'javascript:alert(1)',
        'konto',
        '/login',
        '/registrieren?from=/konto',
      ]) {
        expect(safeReturnPath(bad), isNull, reason: '$bad');
      }
    });
  });
}
