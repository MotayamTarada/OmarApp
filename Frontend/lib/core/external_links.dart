import 'package:url_launcher/url_launcher.dart';

/// Opens URLs outside the app (browser / PDF viewer). An interface so tests
/// can record the URL instead of launching anything.
abstract interface class ExternalLinks {
  /// Returns false if no app could open the URL.
  Future<bool> open(Uri uri);
}

class UrlLauncherLinks implements ExternalLinks {
  const UrlLauncherLinks();

  @override
  Future<bool> open(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
}
