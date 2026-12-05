import 'package:flutter/material.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/config/runtime_config.dart';
import 'core/router/app_router.dart';
import 'core/storage/language_storage.dart';
import 'core/storage/theme_storage.dart';
import 'core/storage/token_storage.dart';
import 'features/request_form/media/media_picker_service.dart';
import 'providers/auth_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/theme_provider.dart';
import 'services/auth_api.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = SecureTokenStorage();
  // Web: config.json next to index.html can change the API address after
  // hosting; otherwise (and on Android/iOS) the build-time address is used.
  final apiBaseUrl = await RuntimeConfig.apiBaseUrl();
  final api = ApiClient(
    baseUrl: apiBaseUrl,
    tokenStorage: tokenStorage,
  );
  final auth = AuthProvider(
    authApi: AuthApi(api),
    tokenStorage: tokenStorage,
    apiClient: api,
  );

  // Restore a saved login before the first frame, so the router knows
  // whether protected pages are allowed. Capped by sessionRestoreTimeout.
  await auth.restore();

  // German unless the user chose English on this device before.
  final locale = LocaleProvider(SecureLanguageStorage());
  await locale.restore();

  // Light or dark: the system setting unless the user picked one before.
  final theme = ThemeModeProvider(SecureThemeStorage());
  await theme.restore();

  runApp(
    BrovialApp(
      auth: auth,
      api: api,
      mediaPicker: ImagePickerMediaService(),
      localeProvider: locale,
      themeProvider: theme,
    ),
  );

  // Once the start page is on screen, fetch the lazy page groups in the
  // background, so opening the request form, customer or admin pages is
  // instant. An admin who logs in later gets the admin pages right away.
  Future<void>.delayed(const Duration(seconds: 2), () => preloadPages(isAdmin: auth.isAdmin));
  auth.addListener(() {
    if (auth.isAdmin) adminPages.load().ignore();
  });
}
