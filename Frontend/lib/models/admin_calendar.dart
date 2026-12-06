import 'package:flutter/painting.dart';

import 'appointment.dart';
import 'json_read.dart';
import 'service_request.dart';

/// "#1565C0" → Color; anything else → null.
Color? parseHexColor(String? hex) {
  if (hex == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) return null;
  return Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));
}

/// Color → "#1565C0"
String toHexColor(Color c) {
  final rgb = c.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// One appointment as the admin sees it (GET /admin/appointments…).
class AdminAppointment {
  const AdminAppointment({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    this.requestId,
    this.requestNumber,
    this.requestTitle,
    this.requestStatus,
    this.customerId,
    this.customerName,
    this.customerPhone,
    this.customerEmail,
    this.street,
    this.zip,
    this.city,
    this.employeeId,
    this.employeeName,
    this.employeeColor,
    this.notes,
  });

  factory AdminAppointment.fromJson(Map<String, dynamic> json) => AdminAppointment(
        id: readInt(json, 'id'),
        title: readString(json, 'title'),
        startsAt: readDateTime(json, 'starts_at'),
        endsAt: readDateTime(json, 'ends_at'),
        status: AppointmentStatus.fromJson(json['status']),
        requestId: json['request_id'] == null ? null : readInt(json, 'request_id'),
        requestNumber: readStringOrNull(json, 'request_number'),
        requestTitle: readStringOrNull(json, 'request_title'),
        requestStatus: json['request_status'] == null ? null : RequestStatus.fromJson(json['request_status']),
        customerId: json['customer_id'] == null ? null : readInt(json, 'customer_id'),
        customerName: readStringOrNull(json, 'customer_name'),
        customerPhone: readStringOrNull(json, 'customer_phone'),
        customerEmail: readStringOrNull(json, 'customer_email'),
        street: readStringOrNull(json, 'street'),
        zip: readStringOrNull(json, 'zip'),
        city: readStringOrNull(json, 'city'),
        employeeId: json['employee_id'] == null ? null : readInt(json, 'employee_id'),
        employeeName: readStringOrNull(json, 'employee_name'),
        employeeColor: parseHexColor(readStringOrNull(json, 'employee_color')),
        notes: readStringOrNull(json, 'notes'),
      );

  final int id;
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;
  final AppointmentStatus status;
  final int? requestId;
  final String? requestNumber;
  final String? requestTitle;
  final RequestStatus? requestStatus;
  final int? customerId;
  final String? customerName;
  final String? customerPhone;
  final String? customerEmail;
  final String? street;
  final String? zip;
  final String? city;
  final int? employeeId;
  final String? employeeName;
  final Color? employeeColor;
  final String? notes;

  /// Requested or confirmed: still to happen, may be moved.
  bool get isOpen => status == AppointmentStatus.angefragt || status == AppointmentStatus.bestaetigt;

  /// The server marks jobs done only once they have started.
  bool canCompleteAt(DateTime now) => status == AppointmentStatus.bestaetigt && !startsAt.isAfter(now);

  String? get address {
    final place = [zip, city].whereType<String>().join(' ');
    final parts = [street, place].whereType<String>().where((s) => s.trim().isNotEmpty);
    return parts.isEmpty ? null : parts.join(', ');
  }
}

/// Employee row (GET /admin/employees). Hourly rate in cents.
class Employee {
  const Employee({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.color,
    required this.isActive,
    this.email,
    this.phone,
    this.position,
    this.hourlyRateCents,
    this.hasLogin = false,
    this.appointmentCount = 0,
    this.upcomingCount = 0,
  });

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: readInt(json, 'id'),
        firstName: readString(json, 'first_name'),
        lastName: readString(json, 'last_name'),
        color: parseHexColor(readStringOrNull(json, 'calendar_color')) ?? const Color(0xFFFFC400),
        isActive: json['is_active'] == true || json['is_active'] == 1,
        email: readStringOrNull(json, 'email'),
        phone: readStringOrNull(json, 'phone'),
        position: readStringOrNull(json, 'position'),
        hourlyRateCents: json['hourly_rate'] == null ? null : readCents(json, 'hourly_rate'),
        hasLogin: json['has_login'] == true,
        appointmentCount: json['appointment_count'] is int ? json['appointment_count'] as int : 0,
        upcomingCount: json['upcoming_count'] is int ? json['upcoming_count'] as int : 0,
      );

  final int id;
  final String firstName;
  final String lastName;
  final Color color;
  final bool isActive;
  final String? email;
  final String? phone;
  final String? position;
  final int? hourlyRateCents;
  final bool hasLogin;
  final int appointmentCount;
  final int upcomingCount;

  String get fullName => '$firstName $lastName';

  /// Only employees without any appointment history and without login may be deleted.
  bool get canDelete => appointmentCount == 0 && !hasLogin;
}

/// GET /admin/employees/{id}: the employee plus the next open appointments.
class EmployeeDetail {
  const EmployeeDetail({required this.employee, required this.upcoming});

  factory EmployeeDetail.fromJson(Map<String, dynamic> json) => EmployeeDetail(
        employee: Employee.fromJson(json),
        upcoming: readObjectList(json, 'upcoming').map(AdminAppointment.fromJson).toList(),
      );

  final Employee employee;
  final List<AdminAppointment> upcoming;
}

enum EmployeeFilter {
  active('active'),
  inactive('inactive'),
  all('all');

  const EmployeeFilter(this.apiValue);
  final String apiValue;
}
