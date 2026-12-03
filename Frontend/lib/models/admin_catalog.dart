import 'json_read.dart';
import 'question.dart';
import 'service_request.dart';

/// Malerarbeiten / Streichen are not offered; the server and the database
/// refuse these words in the catalog. Same check as the server's for an
/// immediate message.
final RegExp paintingPattern = RegExp('maler|streich', caseSensitive: false);

bool mentionsPainting(String text) => paintingPattern.hasMatch(text);

/// A service as the admin sees it: also inactive ones, with usage counts.
class CatalogService {
  const CatalogService({
    required this.id,
    required this.name,
    required this.slug,
    required this.icon,
    required this.sortOrder,
    required this.isActive,
    this.shortDescription,
    this.description,
    this.questionCount = 0,
    this.activeQuestionCount = 0,
    this.requestCount = 0,
    this.questions = const [],
  });

  factory CatalogService.fromJson(Map<String, dynamic> json) => CatalogService(
        id: readInt(json, 'id'),
        name: readString(json, 'name'),
        slug: readString(json, 'slug'),
        icon: readString(json, 'icon'),
        sortOrder: readInt(json, 'sort_order'),
        isActive: json['is_active'] == true,
        shortDescription: readStringOrNull(json, 'short_description'),
        description: readStringOrNull(json, 'description'),
        questionCount: json['question_count'] is int ? json['question_count'] as int : 0,
        activeQuestionCount: json['active_question_count'] is int ? json['active_question_count'] as int : 0,
        requestCount: json['request_count'] is int ? json['request_count'] as int : 0,
        questions: json['questions'] == null ? const [] : readObjectList(json, 'questions').map(CatalogQuestion.fromJson).toList(),
      );

  final int id;
  final String name;
  final String slug;
  final String icon;
  final int sortOrder;
  final bool isActive;
  final String? shortDescription;
  final String? description;
  final int questionCount;
  final int activeQuestionCount;

  /// Requests that contain this service: then it can only be deactivated.
  final int requestCount;
  final List<CatalogQuestion> questions;

  bool get canDelete => requestCount == 0;
}

class CatalogQuestion {
  const CatalogQuestion({
    required this.id,
    required this.serviceId,
    required this.label,
    required this.fieldType,
    required this.category,
    required this.isRequired,
    required this.isActive,
    required this.sortOrder,
    this.helpText,
    this.placeholder,
    this.unit,
    this.minValue,
    this.maxValue,
    this.answerCount = 0,
    this.options = const [],
  });

  factory CatalogQuestion.fromJson(Map<String, dynamic> json) => CatalogQuestion(
        id: readInt(json, 'id'),
        serviceId: readInt(json, 'service_id'),
        label: readString(json, 'label'),
        fieldType: FieldType.tryParse(json['field_type']) ?? FieldType.text,
        category: readStringOrNull(json, 'category') ?? 'allgemein',
        isRequired: json['is_required'] == true,
        isActive: json['is_active'] == true,
        sortOrder: readInt(json, 'sort_order'),
        helpText: readStringOrNull(json, 'help_text'),
        placeholder: readStringOrNull(json, 'placeholder'),
        unit: QuantityUnit.tryParse(json['unit']),
        minValue: readDoubleOrNull(json, 'min_value'),
        maxValue: readDoubleOrNull(json, 'max_value'),
        answerCount: json['answer_count'] is int ? json['answer_count'] as int : 0,
        options: json['options'] == null ? const [] : readObjectList(json, 'options').map(CatalogOption.fromJson).toList(),
      );

  final int id;
  final int serviceId;
  final String label;
  final FieldType fieldType;
  final String category;
  final bool isRequired;
  final bool isActive;
  final int sortOrder;
  final String? helpText;
  final String? placeholder;
  final QuantityUnit? unit;
  final double? minValue;
  final double? maxValue;

  /// Requests that answered it: then type changes and deleting are refused.
  final int answerCount;
  final List<CatalogOption> options;

  bool get isChoice => fieldType.isChoice;
  bool get canDelete => answerCount == 0;

  /// A choice question without active options is hidden from the customer form.
  bool get hiddenForLackOfOptions => isChoice && options.every((o) => !o.isActive);
}

class CatalogOption {
  const CatalogOption({
    required this.id,
    required this.questionId,
    required this.label,
    required this.value,
    required this.isActive,
    required this.sortOrder,
    this.answerCount = 0,
  });

  factory CatalogOption.fromJson(Map<String, dynamic> json) => CatalogOption(
        id: readInt(json, 'id'),
        questionId: readInt(json, 'question_id'),
        label: readString(json, 'label'),
        value: readString(json, 'value'),
        isActive: json['is_active'] == true,
        sortOrder: readInt(json, 'sort_order'),
        answerCount: json['answer_count'] is int ? json['answer_count'] as int : 0,
      );

  final int id;
  final int questionId;
  final String label;
  final String value;
  final bool isActive;
  final int sortOrder;
  final int answerCount;

  bool get canDelete => answerCount == 0;
}

/// One row of the admin inbox (GET /admin/conversations).
class Conversation {
  const Conversation({
    required this.requestId,
    required this.requestNumber,
    required this.title,
    required this.status,
    required this.customerName,
    required this.lastBody,
    required this.lastMessageAt,
    required this.lastFromCustomer,
    required this.unread,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
        requestId: readInt(json, 'request_id'),
        requestNumber: readString(json, 'request_number'),
        title: readString(json, 'title'),
        status: RequestStatus.fromJson(json['status']),
        customerName: readString(json, 'customer_name'),
        lastBody: readString(json, 'last_body'),
        lastMessageAt: readDateTime(json, 'last_message_at'),
        lastFromCustomer: json['last_from_customer'] == true,
        unread: readInt(json, 'unread'),
      );

  final int requestId;
  final String requestNumber;
  final String title;
  final RequestStatus status;
  final String customerName;
  final String lastBody;
  final DateTime lastMessageAt;
  final bool lastFromCustomer;
  final int unread;
}

/// Swaps item [index] with its neighbour ([delta] = -1 up, +1 down); returns the new id order.
List<int> movedIds(List<int> ids, int index, int delta) {
  final target = index + delta;
  if (target < 0 || target >= ids.length) return ids;
  final copy = [...ids];
  final tmp = copy[index];
  copy[index] = copy[target];
  copy[target] = tmp;
  return copy;
}
