import 'form_answer.dart';

/// Everything the customer entered, in the shape of POST /requests.
class RequestDraft {
  const RequestDraft({
    required this.serviceIds,
    required this.answers,
    required this.street,
    required this.zip,
    required this.city,
    this.notes = const {},
    this.description,
    this.preferredDate,
  });

  /// Selected services, in catalog order.
  final List<int> serviceIds;

  /// serviceId → questionId → answer.
  final Map<int, Map<int, FormAnswer>> answers;

  /// serviceId → optional note.
  final Map<int, String> notes;
  final String street;
  final String zip;
  final String city;
  final String? description;
  final DateTime? preferredDate;

  /// Only selected services are sent, and only non-empty answers.
  Map<String, Object?> toJson() {
    String? opt(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();
    return {
      'street': street.trim(),
      'zip': zip.trim(),
      'city': city.trim(),
      'description': ?opt(description),
      if (preferredDate != null) 'preferred_date': formatApiDate(preferredDate!),
      'services': [
        for (final serviceId in serviceIds)
          {
            'service_id': serviceId,
            'note': ?opt(notes[serviceId]),
            'answers': [
              for (final MapEntry(key: questionId, value: answer)
                  in (answers[serviceId] ?? const <int, FormAnswer>{}).entries)
                if (!answer.isEmpty) answer.toJson(questionId),
            ],
          },
      ],
    };
  }
}
