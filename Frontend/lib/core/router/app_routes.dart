/// All app paths (German URLs on the web).
abstract final class AppRoutes {
  static const String home = '/';
  static const String services = '/leistungen';
  /// A service card opens the request form for that trade (its questions).
  /// Old `/leistungen/ID` links redirect there too.
  static String service(int id) => newRequestFor(id);
  static const String newRequest = '/anfrage';
  static String newRequestFor(int serviceId) =>
      Uri(path: newRequest, queryParameters: {'leistung': '$serviceId'})
          .toString();
  static const String login = '/login';
  static const String register = '/registrieren';
  static const String account = '/konto';
  static const String requests = '/anfragen';
  static const String offers = '/angebote';
  static const String appointments = '/termine';
  static const String guestInspection = '/besichtigung';
  static const String standaloneInspection = '$appointments/besichtigung';
  static const String messages = '/nachrichten';
  static const String invoices = '/rechnungen';
  static const String notifications = '/benachrichtigungen';
  static const String admin = '/admin';
  static const String references = '/referenzen';
  static const String contact = '/kontakt';
  static const String imprint = '/impressum';
  static const String privacy = '/datenschutz';
  static const String terms = '/agb';
  static String offer(int id) => '$offers/$id';
  static String invoice(int id) => '$invoices/$id';
  static String chat(int requestId) => '$requests/$requestId/chat';
  static String bookAppointment(int requestId, {bool inspection = false}) =>
      Uri(path: '$appointments/neu', queryParameters: {'anfrage': '$requestId', if (inspection) 'besichtigung': '1'}).toString();

  /// Paths that need a login (the path itself and everything below it).
  /// The request form is open to guests: they can send without an account.
  static const List<String> protectedPaths = [
    account,
    requests,
    offers,
    appointments,
    messages,
    invoices,
    notifications,
    admin,
  ];

  /// Customer pages: their API endpoints answer other roles with 403.
  static const List<String> customerOnlyPaths = [
    newRequest,
    requests,
    offers,
    appointments,
    messages,
    invoices,
  ];

  static String loginWithReturn(String from) =>
      Uri(path: login, queryParameters: {'from': from}).toString();
}

/// Login redirect rules, kept free of Flutter types so they are easy to test.
///
/// * logged out + protected path: `/login?from=<path>`
/// * logged in + `/login` or `/registrieren`: back to `from` (or home)
/// * `/admin` without admin role: home
/// * customer pages (`/anfrage`, `/anfragen`, `/angebote`, …) without customer role: home
/// * `/anfrage` itself is open to guests (sent without an account)
String? authRedirect({
  required bool loggedIn,
  required bool isAdmin,
  required Uri uri,
  bool isCustomer = true,
}) {
  final path = uri.path;
  bool under(String prefix) => path == prefix || path.startsWith('$prefix/');

  if (!loggedIn && AppRoutes.protectedPaths.any(under)) {
    return AppRoutes.loginWithReturn(uri.toString());
  }
  if (loggedIn && (path == AppRoutes.login || path == AppRoutes.register)) {
    return safeReturnPath(uri.queryParameters['from']) ?? AppRoutes.home;
  }
  if (loggedIn && under(AppRoutes.admin) && !isAdmin) {
    return AppRoutes.home;
  }
  if (loggedIn && !isCustomer && AppRoutes.customerOnlyPaths.any(under)) {
    return AppRoutes.home;
  }
  return null;
}

/// Accepts only in-app paths as a return target, so `?from=` cannot be used
/// to send users to another site (open redirect).
String? safeReturnPath(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) {
    return null;
  }
  if (from.contains(r'\')) return null;
  final uri = Uri.tryParse(from);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  if (uri.path == AppRoutes.login || uri.path == AppRoutes.register) {
    return null;
  }
  return from;
}
