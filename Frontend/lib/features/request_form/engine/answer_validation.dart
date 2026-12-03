import '../../../core/formatting.dart';
import '../../../core/l10n/l10n.dart';
import '../../../models/form_answer.dart';
import '../../../models/question.dart';

/// Limits shared with Backend/src/Validation/RequestValidator.php.
abstract final class AnswerLimits {
  static const int textMax = 255;
  static const int textareaMax = 5000;
  static const int noteMax = 500;
  static const double numberMax = 999999999.99; // DECIMAL(12,2)
}

/// German error message for [answer] to [question], or null if it is valid.
/// Mirrors the server rules so most mistakes are caught before sending.
String? validateAnswer(Question question, FormAnswer? answer, AppLocalizations l10n) {
  if (answer == null || answer.isEmpty || !answerFits(question.fieldType, answer)) {
    return question.isRequired ? l10n.formErrorRequired : null;
  }

  switch (answer) {
    case NumberAnswer():
      final value = answer.value;
      if (value == null) return l10n.formErrorNumber;
      if (answer.decimals > 2) return l10n.formErrorDecimals;
      final min = question.minValue;
      if (min != null && value < min) return l10n.formErrorMin(formatNumber(min));
      final max = question.maxValue ?? AnswerLimits.numberMax;
      if (value > max) return l10n.formErrorMax(formatNumber(max));
      return null;

    case TextAnswer():
      final limit = question.fieldType == FieldType.textarea
          ? AnswerLimits.textareaMax
          : AnswerLimits.textMax;
      return answer.text.trim().runes.length > limit ? l10n.formErrorTooLong(limit) : null;

    case ChoiceAnswer():
      final allowed = {for (final o in question.options) o.id};
      final valid = answer.optionIds.every(allowed.contains) &&
          (question.fieldType == FieldType.multiChoice || answer.optionIds.length == 1);
      return valid ? null : l10n.formErrorRequired;

    case BoolAnswer():
    case DateAnswer():
      return null;
  }
}
