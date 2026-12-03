import 'admin_calendar.dart';
import 'invoice.dart';
import 'json_read.dart';
import 'offer.dart';
import 'review.dart';
import 'service_request.dart';

/// Figures of GET /admin/dashboard. Money in cents.
class AdminDashboard {
  const AdminDashboard({
    required this.byStatus,
    required this.openRequests,
    required this.inProgress,
    required this.offersAwaiting,
    required this.offerDrafts,
    required this.revenueMonthNet,
    required this.revenueYearNet,
    required this.openInvoices,
    required this.openInvoicesSum,
    required this.overdueInvoices,
    required this.overdueInvoicesSum,
    required this.appointmentsNext7Days,
    required this.appointmentsRequested,
    required this.upcoming,
    required this.unreadMessages,
    required this.recentRequests,
    this.reviewCount = 0,
    this.reviewAverage,
  });

  factory AdminDashboard.fromJson(Map<String, dynamic> json) {
    final requests = readObject(json, 'requests');
    final offers = readObject(json, 'offers');
    final revenue = readObject(json, 'revenue');
    final invoices = readObject(json, 'invoices');
    final appointments = readObject(json, 'appointments');
    final byStatus = readObject(requests, 'by_status');
    return AdminDashboard(
      byStatus: {
        for (final s in RequestStatus.values)
          if (s != RequestStatus.unknown) s: byStatus[s.apiValue] is int ? byStatus[s.apiValue] as int : 0,
      },
      openRequests: readInt(requests, 'open'),
      inProgress: readInt(requests, 'in_progress'),
      offersAwaiting: readInt(offers, 'awaiting_answer'),
      offerDrafts: readInt(offers, 'drafts'),
      revenueMonthNet: readCents(revenue, 'month_net'),
      revenueYearNet: readCents(revenue, 'year_net'),
      openInvoices: readInt(invoices, 'open_count'),
      openInvoicesSum: readCents(invoices, 'open_sum'),
      overdueInvoices: readInt(invoices, 'overdue_count'),
      overdueInvoicesSum: readCents(invoices, 'overdue_sum'),
      appointmentsNext7Days: readInt(appointments, 'next_7_days'),
      appointmentsRequested: readInt(appointments, 'requested'),
      upcoming: readObjectList(appointments, 'upcoming').map(UpcomingAppointment.fromJson).toList(),
      unreadMessages: readInt(json, 'unread_messages'),
      recentRequests: readObjectList(json, 'recent_requests').map(AdminRequestRow.fromJson).toList(),
      reviewCount: json['reviews'] is Map ? readInt(readObject(json, 'reviews'), 'count') : 0,
      reviewAverage: json['reviews'] is Map ? readDoubleOrNull(readObject(json, 'reviews'), 'average') : null,
    );
  }

  final Map<RequestStatus, int> byStatus;
  final int openRequests;
  final int inProgress;
  final int offersAwaiting;
  final int offerDrafts;
  final int revenueMonthNet;
  final int revenueYearNet;
  final int openInvoices;
  final int openInvoicesSum;
  final int overdueInvoices;
  final int overdueInvoicesSum;
  final int appointmentsNext7Days;
  final int appointmentsRequested;
  final List<UpcomingAppointment> upcoming;
  final int unreadMessages;
  final List<AdminRequestRow> recentRequests;
  final int reviewCount;
  final double? reviewAverage;
}

class UpcomingAppointment {
  const UpcomingAppointment({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    this.requestId,
    this.customerName,
    this.employeeName,
  });

  factory UpcomingAppointment.fromJson(Map<String, dynamic> json) => UpcomingAppointment(
        id: readInt(json, 'id'),
        title: readString(json, 'title'),
        startsAt: readDateTime(json, 'starts_at'),
        endsAt: readDateTime(json, 'ends_at'),
        status: readString(json, 'status'),
        requestId: json['request_id'] == null ? null : readInt(json, 'request_id'),
        customerName: readStringOrNull(json, 'customer_name'),
        employeeName: readStringOrNull(json, 'employee_name'),
      );

  final int id;
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;
  final String status;
  final int? requestId;
  final String? customerName;
  final String? employeeName;
}

/// Row of GET /admin/requests (and the dashboard's recent requests).
class AdminRequestRow {
  const AdminRequestRow({
    required this.id,
    required this.number,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.customerName,
    this.customerIsGuest = false,
    this.city,
    this.offerCount = 0,
    this.unreadMessages = 0,
    this.services = const [],
  });

  factory AdminRequestRow.fromJson(Map<String, dynamic> json) => AdminRequestRow(
        id: readInt(json, 'id'),
        number: readString(json, 'request_number'),
        title: readString(json, 'title'),
        status: RequestStatus.fromJson(json['status']),
        createdAt: readDateTime(json, 'created_at'),
        customerName: readString(json, 'customer_name'),
        customerIsGuest: json['customer_is_guest'] == true,
        city: readStringOrNull(json, 'city'),
        offerCount: json['offer_count'] == null ? 0 : readInt(json, 'offer_count'),
        unreadMessages: json['unread_messages'] == null ? 0 : readInt(json, 'unread_messages'),
        services: json['services'] == null ? const [] : readObjectList(json, 'services').map(RequestServiceRef.fromJson).toList(),
      );

  final int id;
  final String number;
  final String title;
  final RequestStatus status;
  final DateTime createdAt;
  final String customerName;

  /// Sent without an account (no login; contact by phone or email).
  final bool customerIsGuest;
  final String? city;
  final int offerCount;
  final int unreadMessages;
  final List<RequestServiceRef> services;
}

class AdminRequestPage {
  const AdminRequestPage({required this.items, required this.page, required this.totalPages, required this.total});

  factory AdminRequestPage.fromJson(Map<String, dynamic> json) {
    final meta = readObject(json, 'meta');
    return AdminRequestPage(
      items: readObjectList(json, 'requests').map(AdminRequestRow.fromJson).toList(),
      page: readInt(meta, 'page'),
      totalPages: readInt(meta, 'total_pages'),
      total: readInt(meta, 'total'),
    );
  }

  final List<AdminRequestRow> items;
  final int page;
  final int totalPages;
  final int total;

  bool get hasMore => page < totalPages;
}

/// Contact data of a customer as the admin sees it.
class CustomerContact {
  const CustomerContact({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    this.company,
    this.street,
    this.zip,
    this.city,
    this.isGuest = false,
  });

  factory CustomerContact.fromJson(Map<String, dynamic> json) => CustomerContact(
        id: readInt(json, 'id'),
        firstName: readString(json, 'first_name'),
        lastName: readString(json, 'last_name'),
        email: readString(json, 'email'),
        phone: readStringOrNull(json, 'phone'),
        company: readStringOrNull(json, 'company'),
        street: readStringOrNull(json, 'street'),
        zip: readStringOrNull(json, 'zip'),
        city: readStringOrNull(json, 'city'),
        isGuest: json['is_guest'] == true,
      );

  /// Sent requests without an account (no login; contact by phone or email).
  final bool isGuest;
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String? company;
  final String? street;
  final String? zip;
  final String? city;

  String get fullName => '$firstName $lastName';

  String? get address {
    final place = [zip, city].whereType<String>().join(' ');
    final parts = [street, place].whereType<String>().where((s) => s.trim().isNotEmpty);
    return parts.isEmpty ? null : parts.join(', ');
  }
}

/// GET /admin/requests/{id}: the customer view of a request plus contact and offers.
class AdminRequestDetail {
  const AdminRequestDetail({
    required this.request,
    required this.customer,
    required this.offers,
    this.appointments = const [],
    this.invoices = const [],
    this.review,
  });

  factory AdminRequestDetail.fromJson(Map<String, dynamic> json) => AdminRequestDetail(
        request: ServiceRequestDetail.fromJson(json),
        customer: json['customer'] == null ? null : CustomerContact.fromJson(readObject(json, 'customer')),
        offers: readObjectList(json, 'offers').map(AdminOfferRef.fromJson).toList(),
        appointments: json['appointments'] == null
            ? const []
            : readObjectList(json, 'appointments').map(AdminAppointment.fromJson).toList(),
        invoices: json['invoices'] == null ? const [] : readObjectList(json, 'invoices').map(Invoice.fromJson).toList(),
        review: json['review'] is Map<String, dynamic> ? Review.fromJson(json['review'] as Map<String, dynamic>) : null,
      );

  final ServiceRequestDetail request;
  final CustomerContact? customer;
  final List<AdminOfferRef> offers;
  final List<AdminAppointment> appointments;
  final List<Invoice> invoices;
  final Review? review;
}

class AdminOfferRef {
  const AdminOfferRef({required this.id, required this.number, required this.status, required this.grossCents, this.validUntil, this.sentAt});

  factory AdminOfferRef.fromJson(Map<String, dynamic> json) => AdminOfferRef(
        id: readInt(json, 'id'),
        number: readString(json, 'offer_number'),
        status: OfferStatus.fromJson(json['status']),
        grossCents: readCents(json, 'gross_total'),
        validUntil: readDateOrNull(json, 'valid_until'),
        sentAt: readDateTimeOrNull(json, 'sent_at'),
      );

  final int id;
  final String number;
  final OfferStatus status;
  final int grossCents;
  final DateTime? validUntil;
  final DateTime? sentAt;
}

class CustomerRow {
  const CustomerRow({
    required this.id,
    required this.name,
    required this.email,
    required this.requestCount,
    required this.isActive,
    required this.createdAt,
    this.city,
    this.company,
    this.isGuest = false,
  });

  factory CustomerRow.fromJson(Map<String, dynamic> json) => CustomerRow(
        id: readInt(json, 'id'),
        name: '${readString(json, 'first_name')} ${readString(json, 'last_name')}',
        email: readString(json, 'email'),
        requestCount: readInt(json, 'request_count'),
        isActive: json['is_active'] == true,
        createdAt: readDateTime(json, 'created_at'),
        city: readStringOrNull(json, 'city'),
        company: readStringOrNull(json, 'company'),
        isGuest: json['is_guest'] == true,
      );

  /// No account: only sent requests without registering.
  final bool isGuest;
  final int id;
  final String name;
  final String email;
  final int requestCount;
  final bool isActive;
  final DateTime createdAt;
  final String? city;
  final String? company;
}

class CustomerDetail {
  const CustomerDetail({
    required this.contact,
    required this.isActive,
    required this.createdAt,
    required this.requests,
    required this.paidCents,
    required this.outstandingCents,
  });

  factory CustomerDetail.fromJson(Map<String, dynamic> json) {
    final invoices = readObject(json, 'invoices');
    return CustomerDetail(
      contact: CustomerContact.fromJson(json),
      isActive: json['is_active'] == true,
      createdAt: readDateTime(json, 'created_at'),
      requests: readObjectList(json, 'requests').map(ServiceRequestSummary.fromJson).toList(),
      paidCents: readCents(invoices, 'paid'),
      outstandingCents: readCents(invoices, 'outstanding'),
    );
  }

  final CustomerContact contact;
  final bool isActive;
  final DateTime createdAt;
  final List<ServiceRequestSummary> requests;
  final int paidCents;
  final int outstandingCents;
}

/// Manual status changes the server allows (ServiceRequest::MANUAL_TRANSITIONS).
const Map<RequestStatus, List<RequestStatus>> manualStatusTransitions = {
  RequestStatus.neu: [RequestStatus.storniert],
  RequestStatus.angebotErstellt: [RequestStatus.storniert],
  RequestStatus.angenommen: [RequestStatus.geplant, RequestStatus.inArbeit, RequestStatus.storniert],
  RequestStatus.geplant: [RequestStatus.inArbeit, RequestStatus.storniert],
  RequestStatus.inArbeit: [RequestStatus.abgeschlossen, RequestStatus.storniert],
};
