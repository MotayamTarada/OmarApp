import 'json_read.dart';

/// Field types of the dynamic request form (questions.field_type).
enum FieldType {
  singleChoice('single_choice'),
  multiChoice('multi_choice'),
  number('number'),
  text('text'),
  textarea('textarea'),
  boolean('boolean'),
  date('date');

  const FieldType(this.apiValue);
  final String apiValue;

  bool get isChoice => this == singleChoice || this == multiChoice;

  /// Null for types this app version does not know yet.
  static FieldType? tryParse(Object? value) {
    for (final type in values) {
      if (type.apiValue == value) return type;
    }
    return null;
  }
}

/// Quantity units (questions.unit).
enum QuantityUnit {
  squareMeters('m2'),
  meters('m'),
  pieces('stueck');

  const QuantityUnit(this.apiValue);
  final String apiValue;

  static QuantityUnit? tryParse(Object? value) {
    for (final unit in values) {
      if (unit.apiValue == value) return unit;
    }
    return null;
  }
}

/// Grouping of questions in the form (questions.category).
enum QuestionCategory {
  general('allgemein'),
  quantity('menge'),
  material('material');

  const QuestionCategory(this.apiValue);
  final String apiValue;

  static QuestionCategory fromJson(Object? value) {
    for (final category in values) {
      if (category.apiValue == value) return category;
    }
    return QuestionCategory.general;
  }
}

class QuestionOption {
  const QuestionOption({
    required this.id,
    required this.label,
    required this.value,
  });

  factory QuestionOption.fromJson(Map<String, dynamic> json) => QuestionOption(
        id: readInt(json, 'id'),
        label: readString(json, 'label'),
        value: readString(json, 'value'),
      );

  final int id;
  final String label;
  final String value;
}

/// One question of a service's request form (GET /services/{id}/questions).
class Question {
  const Question({
    required this.id,
    required this.serviceId,
    required this.label,
    required this.fieldType,
    this.category = QuestionCategory.general,
    this.helpText,
    this.placeholder,
    this.unit,
    this.minValue,
    this.maxValue,
    this.isRequired = false,
    this.sortOrder = 0,
    this.options = const [],
  });

  /// Throws [FormatException] for malformed data or an unknown field type.
  factory Question.fromJson(Map<String, dynamic> json) {
    final fieldType = FieldType.tryParse(json['field_type']);
    if (fieldType == null) {
      throw FormatException('Unknown field_type ${json['field_type']}');
    }
    return Question(
      id: readInt(json, 'id'),
      serviceId: readInt(json, 'service_id'),
      label: readString(json, 'label'),
      fieldType: fieldType,
      category: QuestionCategory.fromJson(json['category']),
      helpText: readStringOrNull(json, 'help_text'),
      placeholder: readStringOrNull(json, 'placeholder'),
      unit: QuantityUnit.tryParse(json['unit']),
      minValue: readDoubleOrNull(json, 'min_value'),
      maxValue: readDoubleOrNull(json, 'max_value'),
      isRequired: json['is_required'] == null ? false : readBool(json, 'is_required'),
      sortOrder: json['sort_order'] == null ? 0 : readInt(json, 'sort_order'),
      options: json['options'] == null
          ? const []
          : readObjectList(json, 'options').map(QuestionOption.fromJson).toList(),
    );
  }

  /// Parses a question list. Questions with a field type this app version
  /// does not support (added later by an admin) are skipped, not fatal.
  static List<Question> listFromJson(List<Map<String, dynamic>> items) => [
        for (final item in items)
          if (FieldType.tryParse(item['field_type']) != null)
            Question.fromJson(item),
      ];

  final int id;
  final int serviceId;
  final String label;
  final FieldType fieldType;
  final QuestionCategory category;
  final String? helpText;
  final String? placeholder;
  final QuantityUnit? unit;
  final double? minValue;
  final double? maxValue;
  final bool isRequired;
  final int sortOrder;
  final List<QuestionOption> options;
}
