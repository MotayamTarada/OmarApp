import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/api/api_client.dart';
import 'core/external_links.dart';
import 'core/l10n/l10n.dart';
import 'core/router/app_router.dart';
import 'core/storage/language_storage.dart';
import 'core/storage/theme_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/request_form/guest_request_session.dart';
import 'features/request_form/media/media_picker_service.dart';
import 'features/request_form/pending_request.dart';
import 'models/project_location.dart';
import 'providers/auth_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/notifications_provider.dart';
import 'providers/theme_provider.dart';
import 'services/admin_api.dart';
import 'services/catalog_api.dart';
import 'services/customer_api.dart';
import 'services/projects_api.dart';
import 'services/postal_code_lookup.dart';
import 'services/requests_api.dart';

class BrovialApp extends StatefulWidget {
  const BrovialApp({
    super.key,
    required this.auth,
    required this.api,
    required this.mediaPicker,
    this.links = const UrlLauncherLinks(),
    this.initialLocation = '/',
    this.localeProvider,
    this.themeProvider,
    this.postalCodeLookup = lookupGermanPostalCode,
  });

  final AuthProvider auth;

  /// Shared HTTP client; all API wrappers are built on it.
  final ApiClient api;
  final MediaPickerService mediaPicker;
  final ExternalLinks links;
  final String initialLocation;
  final PostalCodeLookup postalCodeLookup;

  /// App language; defaults to German without a saved choice.
  final LocaleProvider? localeProvider;

  /// Light / dark appearance; follows the system without a saved choice.
  final ThemeModeProvider? themeProvider;

  @override
  State<BrovialApp> createState() => _BrovialAppState();
}

class _BrovialAppState extends State<BrovialApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final ThemeData _lightTheme = AppTheme.light();
  final ThemeData _darkTheme = AppTheme.dark();
  late final GoRouter _router;
  late final CatalogProvider _catalog;
  late final NotificationsProvider _notifications;
  late final ProjectsApi _projects = ProjectsApi(widget.api);
  final PendingRequestStore _pendingRequest = PendingRequestStore();
  final GuestRequestSession _guestRequest = GuestRequestSession();
  late final LocaleProvider _locale = widget.localeProvider ?? LocaleProvider(InMemoryLanguageStorage());
  late final ThemeModeProvider _theme = widget.themeProvider ?? ThemeModeProvider(InMemoryThemeStorage());

  @override
  void initState() {
    super.initState();
    _router = createRouter(widget.auth, initialLocation: widget.initialLocation);
    // Start fetching the catalog right away; the start page needs it.
    _catalog = CatalogProvider(CatalogApi(widget.api))..load();
    _notifications = NotificationsProvider(NotificationsApi(widget.api), widget.auth);
    widget.auth.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    widget.auth.removeListener(_onAuthChanged);
    _router.dispose();
    _catalog.dispose();
    _notifications.dispose();
    super.dispose();
  }

  /// The API rejected the stored token: tell the user why they were logged out.
  void _onAuthChanged() {
    if (!widget.auth.takeSessionExpired()) return;
    final messenger = _messengerKey.currentState;
    final context = _messengerKey.currentContext;
    if (messenger == null || context == null) return;
    messenger.showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).sessionExpired)));
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.api;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProjectLocation()),
        Provider<PostalCodeLookup>.value(value: widget.postalCodeLookup),
        ChangeNotifierProvider<AuthProvider>.value(value: widget.auth),
        ChangeNotifierProvider<CatalogProvider>.value(value: _catalog),
        ChangeNotifierProvider<NotificationsProvider>.value(value: _notifications),
        ChangeNotifierProvider<LocaleProvider>.value(value: _locale),
        ChangeNotifierProvider<ThemeModeProvider>.value(value: _theme),
        Provider<RequestsApi>.value(value: RequestsApi(api)),
        Provider<OffersApi>.value(value: OffersApi(api)),
        Provider<AppointmentsApi>.value(value: AppointmentsApi(api)),
        Provider<ChatApi>.value(value: ChatApi(api)),
        Provider<InvoicesApi>.value(value: InvoicesApi(api)),
        Provider<AdminApi>.value(value: AdminApi(api)),
        Provider<ProjectsApi>.value(value: _projects),
        Provider<PendingRequestStore>.value(value: _pendingRequest),
        Provider<GuestRequestSession>.value(value: _guestRequest),
        Provider<MediaPickerService>.value(value: widget.mediaPicker),
        Provider<ExternalLinks>.value(value: widget.links),
      ],
      child: ListenableBuilder(
        listenable: Listenable.merge([_locale, _theme]),
        builder: (context, _) => MaterialApp.router(
          onGenerateTitle: (context) => context.l10n.appTitle,
          debugShowCheckedModeBanner: false,
          theme: _lightTheme,
          darkTheme: _darkTheme,
          themeMode: _theme.mode,
          // Large system font sizes up to 200 %; beyond that layouts break.
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 2,
            child: child ?? const SizedBox.shrink(),
          ),
          routerConfig: _router,
          scaffoldMessengerKey: _messengerKey,
          locale: _locale.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
        ),
      ),
    );
  }
}
