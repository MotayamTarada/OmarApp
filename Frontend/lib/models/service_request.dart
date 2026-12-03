import 'json_read.dart';
import 'question.dart';
import 'review.dart';

/// Order workflow (requests.status).
enum RequestStatus {
  neu('neu'),
  angebotErstellt('angebot_erstellt'),
  angenommen('angenommen'),
  geplant('geplant'),
  inArbeit('in_arbeit'),
  abgeschlossen('abgeschlossen'),
  storniert('storniert'),

  /// A status this app version does not know yet.
  unknown('');

  const RequestStatus(this.apiValue);
  final String apiValue;

  static RequestStatus fromJson(Object? value) {
    for (final status in values) {
      if (status != unknown && status.apiValue == value) return status;
    }
    return unknown;
  }
}

/// Service as referenced from a request.
class RequestServiceRef {
  const RequestServiceRef({
    required this.id,
    required this.name,
    required this.icon,
    this.note,
  });

  factory RequestServiceRef.fromJson(Map<String, dynamic> json) =>
      RequestServiceRef(
        id: readInt(json, 'id'),
        name: readString(json, 'name'),
        icon: readStringOrNull(json, 'icon') ?? 'handyman',
        note: readStringOrNull(json, 'note'),
      );

  final int id;
  final String name;
  final String icon;
  final String? note;
}

/// One answer as stored with a submitted request.
class SubmittedAnswer {
  const SubmittedAnswer({
    required this.questionId,
    required this.label,
    required this.fieldType,
    this.unit,
    this.value,
    this.options = const [],
  });

  factory SubmittedAnswer.fromJson(Map<String, dynamic> json) {
    final value = json['value'];
    return SubmittedAnswer(
      questionId: readInt(json, 'question_id'),
      label: readString(json, 'label'),
      fieldType: FieldType.tryParse(json['field_type']),
      unit: QuantityUnit.tryParse(json['unit']),
      // Typed by the API: num, bool, "YYYY-MM-DD" or text; null for choices.
      value: value is int ? value.toDouble() : value,
      options: json['options'] == null
          ? const []
          : readObjectList(json, 'options')
              .map((o) => readString(o, 'label'))
              .toList(),
    );
  }

  final int questionId;
  final String label;

  /// Null for a field type this app version does not know.
  final FieldType? fieldType;
  final QuantityUnit? unit;
  final Object? value;

  /// Labels of the selected options (choice questions).
  final List<String> options;
}

class RequestServiceDetail {
  const RequestServiceDetail({required this.service, required this.answers});

  factory RequestServiceDetail.fromJson(Map<String, dynamic> json) =>
      RequestServiceDetail(
        service: RequestServiceRef.fromJson(json),
        answers: json['answers'] == null
            ? const []
            : readObjectList(json, 'answers').map(SubmittedAnswer.fromJson).toList(),
      );

  final RequestServiceRef service;
  final List<SubmittedAnswer> answers;
}

/// An uploaded photo or video. [url] is relative to the API base URL and
/// needs the JWT (GET /requests/{id}/media/{mediaId}).
class RequestMedia {
  const RequestMedia({
    required this.id,
    required this.isVideo,
    required this.originalName,
    required this.sizeBytes,
    required this.mimeType,
    required this.url,
  });

  factory RequestMedia.fromJson(Map<String, dynamic> json) => RequestMedia(
        id: readInt(json, 'id'),
        isVideo: json['media_type'] == 'video',
        originalName: readString(json, 'original_name'),
        sizeBytes: readInt(json, 'size_bytes'),
        mimeType: readString(json, 'mime_type'),
        url: readString(json, 'url'),
      );

  final int id;
  final bool isVideo;
  final String originalName;
  final int sizeBytes;
  final String mimeType;
  final String url;
}

/// List entry from GET /requests.
class ServiceRequestSummary {
  const ServiceRequestSummary({
    required this.id,
    required this.number,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.services,
    this.city,
    this.preferredDate,
    this.unreadMessages = 0,
  });

  factory ServiceRequestSummary.fromJson(Map<String, dynamic> json) =>
      ServiceRequestSummary(
        id: readInt(json, 'id'),
        number: readString(json, 'request_number'),
        title: readString(json, 'title'),
        status: RequestStatus.fromJson(json['status']),
        createdAt: readDateTime(json, 'created_at'),
        city: readStringOrNull(json, 'city'),
        preferredDate: readDateOrNull(json, 'preferred_date'),
        unreadMessages: json['unread_messages'] == null ? 0 : readInt(json, 'unread_messages'),
        services: json['services'] == null
            ? const []
            : readObjectList(json, 'services').map(RequestServiceRef.fromJson).toList(),
      );

  final int id;
  final String number;
  final String title;
  final RequestStatus status;
  final DateTime createdAt;
  final String? city;
  final DateTime? preferredDate;
  final List<RequestServiceRef> services;

  /// Unread chat messages from BROVIAL (list endpoint only).
  final int unreadMessages;
}

/// Full request from GET /requests/{id} and POST /requests.
class ServiceRequestDetail {
  const ServiceRequestDetail({
    required this.summary,
    required this.services,
    this.description,
    this.street,
    this.zip,
    this.media = const [],
    this.review,
    this.canReview = false,
  });

  factory ServiceRequestDetail.fromJson(Map<String, dynamic> json) =>
      ServiceRequestDetail(
        summary: ServiceRequestSummary.fromJson(json),
        description: readStringOrNull(json, 'description'),
        street: readStringOrNull(json, 'street'),
        zip: readStringOrNull(json, 'zip'),
        services: json['services'] == null
            ? const []
            : readObjectList(json, 'services').map(RequestServiceDetail.fromJson).toList(),
        media: json['media'] == null
            ? const []
            : readObjectList(json, 'media').map(RequestMedia.fromJson).toList(),
        review: json['review'] is Map<String, dynamic> ? Review.fromJson(json['review'] as Map<String, dynamic>) : null,
        canReview: json['can_review'] == true,
      );

  final ServiceRequestSummary summary;
  final String? description;
  final String? street;
  final String? zip;
  final List<RequestServiceDetail> services;
  final List<RequestMedia> media;

  /// The customer's rating, once given (one per completed request).
  final Review? review;
  final bool canReview;

  int get id => summary.id;
  String get number => summary.number;
}

/// One page of GET /requests.
class RequestPage {
  const RequestPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  factory RequestPage.fromJson(Map<String, dynamic> json) {
    final meta = readObject(json, 'meta');
    return RequestPage(
      items: readObjectList(json, 'requests').map(ServiceRequestSummary.fromJson).toList(),
      page: readInt(meta, 'page'),
      totalPages: readInt(meta, 'total_pages'),
      total: readInt(meta, 'total'),
    );
  }

  final List<ServiceRequestSummary> items;
  final int page;
  final int totalPages;
  final int total;

  bool get hasMore => page < totalPages;
}
