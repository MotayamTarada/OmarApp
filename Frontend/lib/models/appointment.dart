import 'json_read.dart';

enum AppointmentStatus {
  angefragt('angefragt'),
  bestaetigt('bestaetigt'),
  abgesagt('abgesagt'),
  erledigt('erledigt'),
  unknown('');

  const AppointmentStatus(this.apiValue);
  final String apiValue;

  static AppointmentStatus fromJson(Object? value) =>
      values.firstWhere((s) => s != unknown && s.apiValue == value, orElse: () => unknown);
}

class Appointment {
  const Appointment({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    this.requestId,
    this.requestNumber,
    this.requestTitle,
    this.employeeName,
    this.notes,
  });

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: readInt(json, 'id'),
        title: readString(json, 'title'),
        startsAt: readDateTime(json, 'starts_at'),
        endsAt: readDateTime(json, 'ends_at'),
        status: AppointmentStatus.fromJson(json['status']),
        requestId: json['request_id'] == null ? null : readInt(json, 'request_id'),
        requestNumber: readStringOrNull(json, 'request_number'),
        requestTitle: readStringOrNull(json, 'request_title'),
        employeeName: readStringOrNull(json, 'employee_name'),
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
  final String? employeeName;
  final String? notes;

  bool get isOpen => status == AppointmentStatus.angefragt || status == AppointmentStatus.bestaetigt;

  /// The server allows customer cancellations at least 24 h ahead.
  bool canCancelAt(DateTime now) => isOpen && startsAt.difference(now) >= const Duration(hours: 24);
}
