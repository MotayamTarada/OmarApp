import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_page.dart';
import '../../features/auth/register_page.dart';
import '../../features/catalog/services_page.dart';
import '../../features/contact/contact_section.dart';
import '../../features/errors/not_found_page.dart';
import '../../features/home/home_page.dart';
import '../../features/references/reference_pages.dart';
import '../../features/shell/app_shell.dart';
import '../../models/invoice.dart';
import '../../models/service_request.dart';
import '../../providers/auth_provider.dart';
import 'app_routes.dart';
import 'deferred/admin_pages.dart' deferred as admin;
import 'deferred/customer_pages.dart' deferred as customer;
import 'deferred/legal_pages.dart' deferred as legal;
import 'deferred/request_form_pages.dart' deferred as request_form;
import 'deferred_page.dart';

// Lazy-loaded page groups. On the web each one is a separate file
// (main.dart.js_N.part.js), so the first start only downloads the public
// pages (home, services, references, contact, login).
final adminPages = DeferredLibrary(() => admin.loadLibrary());
final customerPages = DeferredLibrary(() => customer.loadLibrary());
final requestFormPages = DeferredLibrary(() => request_form.loadLibrary());
final legalPages = DeferredLibrary(() => legal.loadLibrary());

/// Downloads the lazy page groups in the background, so later page changes
/// are instant: the request form and customer area for everyone, the admin
/// area only for admins. Failures are ignored here; the page retries on open.
Future<void> preloadPages({required bool isAdmin}) async {
  for (final group in [requestFormPages, customerPages, if (isAdmin) adminPages]) {
    try {
      await group.load();
    } catch (_) {
      // Offline or the file is missing: the page shows a retry button.
    }
  }
}

GoRouter createRouter(AuthProvider auth, {String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: auth,
    redirect: (context, state) => authRedirect(
      loggedIn: auth.isAuthenticated,
      isAdmin: auth.isAdmin,
      isCustomer: auth.isCustomer,
      uri: state.uri,
    ),
    errorBuilder: (context, state) =>
        AppShell(location: state.uri.path, child: const NotFoundPage()),
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          _route(AppRoutes.home, (_) => const HomePage()),
          _route(
            AppRoutes.services,
            (_) => const ServicesPage(),
            routes: [
              // The former service page: a service now opens the request
              // form with that trade chosen (its questions come first).
              GoRoute(
                path: ':id',
                redirect: (_, state) {
                  final id = int.tryParse(state.pathParameters['id'] ?? '');
                  return id == null || id < 1 ? null : AppRoutes.newRequestFor(id);
                },
                pageBuilder: (_, state) => NoTransitionPage<void>(key: state.pageKey, child: const NotFoundPage()),
              ),
            ],
          ),
          _route(
            AppRoutes.newRequest,
            (state) => _requestForm(() => request_form.RequestFormPage(
                  preselectedServiceId: int.tryParse(state.uri.queryParameters['leistung'] ?? ''),
                  sendPending: state.uri.queryParameters['senden'] == '1',
                )),
          ),
          _route(AppRoutes.login, (state) => LoginPage(from: state.uri.queryParameters['from'])),
          _route(AppRoutes.register, (state) => RegisterPage(from: state.uri.queryParameters['from'])),
          _route(AppRoutes.account, (_) => _customer(() => customer.AccountPage())),
          // List and detail pages are siblings, not nested: a nested detail
          // keeps the list page alive underneath, which would then show stale
          // data when returning (e.g. an offer still "Offen" after accepting).
          _route(AppRoutes.requests, (_) => _customer(() => customer.RequestsPage())),
          _route(
            '${AppRoutes.requests}/:id',
            (state) => _withId(state, (id) => _customer(() => customer.RequestDetailPage(key: ValueKey('request-$id'), requestId: id))),
          ),
          _route(
            '${AppRoutes.requests}/:id/chat',
            (state) => _withId(state, (id) => _customer(() => customer.ChatPage(key: ValueKey('chat-$id'), requestId: id))),
          ),
          _route(AppRoutes.offers, (_) => _customer(() => customer.OffersPage())),
          _route(
            '${AppRoutes.offers}/:id',
            (state) => _withId(state, (id) => _customer(() => customer.OfferDetailPage(key: ValueKey('offer-$id'), offerId: id))),
          ),
          _route(AppRoutes.appointments, (_) => _customer(() => customer.AppointmentsPage())),
          _route(AppRoutes.guestInspection, (_) => _customer(() => customer.GuestInspectionPage())),
          _route(AppRoutes.standaloneInspection, (_) => _customer(() => customer.BookAppointmentPage(inspection: true))),
          _route(
            '${AppRoutes.appointments}/neu',
            (state) => _withQueryId(state, 'anfrage', (id) => _customer(() => customer.BookAppointmentPage(
                  requestId: id,
                  inspection: state.uri.queryParameters['besichtigung'] == '1',
                ))),
          ),
          _route(AppRoutes.messages, (_) => _customer(() => customer.MessagesPage())),
          _route(AppRoutes.invoices, (_) => _customer(() => customer.InvoicesPage())),
          _route(
            '${AppRoutes.invoices}/:id',
            (state) => _withId(state, (id) => _customer(() => customer.InvoiceDetailPage(key: ValueKey('invoice-$id'), invoiceId: id))),
          ),
          _route(AppRoutes.contact, (_) => const ContactPage()),
          _route(AppRoutes.imprint, (_) => _legal(() => legal.LegalPage(kind: legal.LegalPageKind.imprint))),
          _route(AppRoutes.privacy, (_) => _legal(() => legal.LegalPage(kind: legal.LegalPageKind.privacy))),
          _route(AppRoutes.terms, (_) => _legal(() => legal.LegalPage(kind: legal.LegalPageKind.terms))),
          _route(AppRoutes.notifications, (_) => _customer(() => customer.NotificationsPage())),
          _route(AppRoutes.admin, (_) => _admin(() => admin.AdminDashboardPage())),
          _route('${AppRoutes.admin}/anfragen', (state) {
            final status = state.uri.queryParameters['status'];
            return _admin(() => admin.AdminRequestsPage(
                  key: ValueKey('admin-requests-$status'),
                  status: switch (RequestStatus.fromJson(status)) {
                    RequestStatus.unknown => null,
                    final s => s,
                  },
                ));
          }),
          _route(
            '${AppRoutes.admin}/anfragen/:id',
            (state) => _withId(state, (id) => _admin(() => admin.AdminRequestDetailPage(key: ValueKey('admin-request-$id'), requestId: id))),
          ),
          _route(
            '${AppRoutes.admin}/anfragen/:id/chat',
            (state) => _withId(state, (id) => _admin(() => admin.AdminChatPage(key: ValueKey('admin-chat-$id'), requestId: id))),
          ),
          _route(
            '${AppRoutes.admin}/nachrichten',
            (state) => _admin(() => admin.AdminMessagesPage(
                  key: ValueKey('admin-messages-${state.uri.queryParameters['filter']}'),
                  unreadOnly: state.uri.queryParameters['filter'] == 'unread',
                )),
          ),
          _route(AppRoutes.references, (state) {
            final service = int.tryParse(state.uri.queryParameters['leistung'] ?? '');
            return ReferencesPage(key: ValueKey('references-$service'), serviceId: service);
          }),
          _route(
            '${AppRoutes.references}/:id',
            (state) => _withId(state, (id) => ReferenceDetailPage(key: ValueKey('reference-$id'), projectId: id)),
          ),
          _route('${AppRoutes.admin}/referenzen', (_) => _admin(() => admin.AdminProjectsPage())),
          _route('${AppRoutes.admin}/referenzen/neu', (_) => _admin(() => admin.AdminNewProjectPage())),
          _route(
            '${AppRoutes.admin}/referenzen/:id',
            (state) => _withId(state, (id) => _admin(() => admin.AdminProjectPage(key: ValueKey('admin-project-$id'), projectId: id))),
          ),
          _route('${AppRoutes.admin}/rechnungen', (state) {
            final status = InvoiceStatus.fromJson(state.uri.queryParameters['status']);
            return _admin(() => admin.AdminInvoicesPage(
                  key: ValueKey('admin-invoices-${status.apiValue}'),
                  status: status == InvoiceStatus.unknown ? null : status,
                ));
          }),
          _route(
            '${AppRoutes.admin}/rechnungen/neu',
            (state) => _withQueryId(state, 'anfrage', (id) => _admin(() => admin.AdminNewInvoicePage(key: ValueKey('new-invoice-$id'), requestId: id))),
          ),
          _route(
            '${AppRoutes.admin}/rechnungen/:id',
            (state) => _withId(state, (id) => _admin(() => admin.AdminInvoicePage(key: ValueKey('admin-invoice-page-$id'), invoiceId: id))),
          ),
          _route('${AppRoutes.admin}/bewertungen', (state) {
            final stars = int.tryParse(state.uri.queryParameters['sterne'] ?? '');
            return _admin(() => admin.AdminReviewsPage(
                  key: ValueKey('admin-reviews-$stars'),
                  rating: stars != null && stars >= 1 && stars <= 5 ? stars : null,
                ));
          }),
          _route('${AppRoutes.admin}/leistungen', (_) => _admin(() => admin.AdminServicesPage())),
          _route('${AppRoutes.admin}/leistungen/neu', (_) => _admin(() => admin.AdminNewServicePage())),
          _route(
            '${AppRoutes.admin}/leistungen/:id',
            (state) => _withId(state, (id) => _admin(() => admin.AdminServicePage(key: ValueKey('admin-service-$id'), serviceId: id))),
          ),
          _route(
            '${AppRoutes.admin}/anfragen/:id/angebot',
            (state) => _withId(state, (id) => _admin(() => admin.OfferBuilderPage(key: ValueKey('builder-request-$id'), requestId: id))),
          ),
          _route(
            '${AppRoutes.admin}/angebote/:id',
            (state) => _withId(state, (id) => _admin(() => admin.OfferBuilderPage(key: ValueKey('builder-offer-$id'), offerId: id))),
          ),
          _route('${AppRoutes.admin}/termine', (state) {
            final q = state.uri.queryParameters;
            final date = DateTime.tryParse(q['datum'] ?? '');
            return _admin(() => admin.AdminCalendarPage(
                  key: ValueKey('admin-calendar-${q['datum']}-${q['ansicht']}'),
                  initialView: admin.CalendarView.fromQuery(q['ansicht']),
                  initialDate: date == null ? null : DateTime(date.year, date.month, date.day),
                ));
          }),
          _route(
            '${AppRoutes.admin}/termine/neu',
            (state) => _withQueryId(state, 'anfrage', (id) => _admin(() => admin.AdminNewAppointmentPage(key: ValueKey('new-appointment-$id'), requestId: id))),
          ),
          _route(
            '${AppRoutes.admin}/termine/:id',
            (state) => _withId(state, (id) => _admin(() => admin.AdminAppointmentPage(key: ValueKey('admin-appointment-$id'), appointmentId: id))),
          ),
          _route('${AppRoutes.admin}/mitarbeiter', (_) => _admin(() => admin.AdminEmployeesPage())),
          _route('${AppRoutes.admin}/mitarbeiter/neu', (_) => _admin(() => admin.AdminNewEmployeePage())),
          _route(
            '${AppRoutes.admin}/mitarbeiter/:id',
            (state) => _withId(state, (id) => _admin(() => admin.AdminEmployeePage(key: ValueKey('admin-employee-$id'), employeeId: id))),
          ),
          _route('${AppRoutes.admin}/kunden', (_) => _admin(() => admin.AdminCustomersPage())),
          _route(
            '${AppRoutes.admin}/kunden/:id',
            (state) => _withId(state, (id) => _admin(() => admin.AdminCustomerDetailPage(key: ValueKey('admin-customer-page-$id'), customerId: id))),
          ),
        ],
      ),
    ],
  );
}

/// A route whose page appears instantly (no transition animation).
GoRoute _route(String path, Widget Function(GoRouterState state) page, {List<RouteBase> routes = const []}) {
  return GoRoute(
    path: path,
    routes: routes,
    pageBuilder: (context, state) => NoTransitionPage<void>(key: state.pageKey, child: page(state)),
  );
}

Widget _admin(Widget Function() page) => DeferredPage(library: adminPages, builder: (_) => page());
Widget _customer(Widget Function() page) => DeferredPage(library: customerPages, builder: (_) => page());
Widget _requestForm(Widget Function() page) => DeferredPage(library: requestFormPages, builder: (_) => page());
Widget _legal(Widget Function() page) => DeferredPage(library: legalPages, builder: (_) => page());

/// Builds a page for a positive numeric `:id`, else the 404 page.
Widget _withId(GoRouterState state, Widget Function(int id) page) {
  final id = int.tryParse(state.pathParameters['id'] ?? '');
  return id == null || id < 1 ? const NotFoundPage() : page(id);
}

/// Builds a page for a positive numeric query parameter (e.g. `?anfrage=12`), else the 404 page.
Widget _withQueryId(GoRouterState state, String name, Widget Function(int id) page) {
  final id = int.tryParse(state.uri.queryParameters[name] ?? '');
  return id == null || id < 1 ? const NotFoundPage() : page(id);
}
