import 'question.dart';

/// The customer's answer to one dynamic question while filling in the form.
/// [toJson] produces the API format of POST /requests.
sealed class FormAnswer {
  const FormAnswer();

  /// True when nothing was entered (counts as unanswered).
  bool get isEmpty;

  Map<String, Object?> toJson(int questionId);
}

/// single_choice / multi_choice: ids of the selected options.
final class ChoiceAnswer extends FormAnswer {
  const ChoiceAnswer(this.optionIds);

  final Set<int> optionIds;

  @override
  bool get isEmpty => optionIds.isEmpty;

  @override
  Map<String, Object?> toJson(int questionId) =>
      {'question_id': questionId, 'option_ids': optionIds.toList()};
}

/// number: kept as typed text ("12,5"), so invalid input can be shown as an
/// error instead of being lost. [value] is the parsed number.
final class NumberAnswer extends FormAnswer {
  const NumberAnswer(this.raw);

  final String raw;

  /// Digits with an optional decimal part; comma or dot as separator.
  static final RegExp pattern = RegExp(r'^\d+([.,]\d+)?$');

  @override
  bool get isEmpty => raw.trim().isEmpty;

  /// Parsed value, or null if [raw] is not a valid number.
  double? get value {
    final text = raw.trim();
    if (!pattern.hasMatch(text)) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  /// Number of digits after the separator.
  int get decimals {
    final text = raw.trim();
    final i = text.indexOf(RegExp('[.,]'));
    return i < 0 ? 0 : text.length - i - 1;
  }

  @override
  Map<String, Object?> toJson(int questionId) =>
      {'question_id': questionId, 'value': value};
}

/// text / textarea.
final class TextAnswer extends FormAnswer {
  const TextAnswer(this.text);

  final String text;

  @override
  bool get isEmpty => text.trim().isEmpty;

  @override
  Map<String, Object?> toJson(int questionId) =>
      {'question_id': questionId, 'value': text.trim()};
}

/// boolean: Ja / Nein. "Not answered" is the absence of a BoolAnswer.
final class BoolAnswer extends FormAnswer {
  const BoolAnswer(this.value);

  final bool value;

  @override
  bool get isEmpty => false;

  @override
  Map<String, Object?> toJson(int questionId) =>
      {'question_id': questionId, 'value': value};
}

/// date: calendar day only.
final class DateAnswer extends FormAnswer {
  const DateAnswer(this.date);

  final DateTime date;

  @override
  bool get isEmpty => false;

  @override
  Map<String, Object?> toJson(int questionId) =>
      {'question_id': questionId, 'value': formatApiDate(date)};
}

/// 2027-01-05 → "2027-01-05" (the API's date format).
String formatApiDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Whether [answer] is the right kind for [type] (guards against stale state).
bool answerFits(FieldType type, FormAnswer answer) => switch (answer) {
      ChoiceAnswer() => type.isChoice,
      NumberAnswer() => type == FieldType.number,
      TextAnswer() => type == FieldType.text || type == FieldType.textarea,
      BoolAnswer() => type == FieldType.boolean,
      DateAnswer() => type == FieldType.date,
    };
