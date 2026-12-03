/// Central app configuration. The API base URL is defined only here.
///
/// The app talks to the BROVIAL PHP API only, never to the database.
///
/// Override the URL per build without changing code:
///
///     flutter run -d chrome
///         (uses the default below: XAMPP Apache on this machine)
///     flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080/OmarApp/Backend/api
///         (Android emulator: 10.0.2.2 is the host machine's localhost)
///     flutter build web --dart-define=API_BASE_URL=https://api.brovial.de/api
///
/// The web app can also take the address from `config.json` after hosting,
/// without a new build (see RuntimeConfig); this value is then the fallback.
abstract final class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080/OmarApp/Backend/api',
  );

  /// Timeout for a single API request.
  static const Duration apiTimeout = Duration(seconds: 15);

  /// Timeout for one file upload (a 100 MB video on a slow connection).
  /// Matches max_input_time = 300 s on the server, plus some slack.
  static const Duration uploadTimeout = Duration(minutes: 6);

  /// How long app start waits to restore a saved login before showing the UI.
  static const Duration sessionRestoreTimeout = Duration(seconds: 5);
}
