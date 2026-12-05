import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/enum_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/theme_context.dart';
import '../../../models/form_answer.dart';
import '../../../models/question.dart';
import 'answer_validation.dart';
import 'date_field.dart';

/// Renders one API question as an input, by its field type:
///
/// | field_type      | input                                   |
/// |-----------------|-----------------------------------------|
/// | single_choice   | choice chips, one selectable            |
/// | multi_choice    | filter chips, several selectable        |
/// | number          | numeric field with unit suffix (m², …)  |
/// | text            | single-line text field                  |
/// | textarea        | multi-line text field                   |
/// | boolean         | "Ja" / "Nein" chips                     |
/// | date            | date picker field                       |
///
/// The widget holds no answer state: it shows [answer] and reports changes
/// through [onChanged] (null = cleared). [errorText] is shown under the input.
class QuestionField extends StatelessWidget {
  const QuestionField({
    super.key,
    required this.question,
    required this.answer,
    required this.onChanged,
    this.errorText,
  });

  final Question question;
  final FormAnswer? answer;
  final ValueChanged<FormAnswer?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final usesInputDecoration = switch (question.fieldType) {
      FieldType.number || FieldType.text || FieldType.textarea || FieldType.date => true,
      _ => false,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question.isRequired ? '${question.label} *' : question.label,
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (question.helpText != null) ...[
          const SizedBox(height: 4),
          Text(
            question.helpText!,
            style: text.bodySmall?.copyWith(color: context.palette.textMuted),
          ),
        ],
        const SizedBox(height: 10),
        _input(context),
        // Inputs with an InputDecoration show the error themselves.
        if (!usesInputDecoration && errorText != null) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              errorText!,
              style: text.bodySmall?.copyWith(color: context.palette.error),
            ),
          ),
        ],
      ],
    );
  }

  Widget _input(BuildContext context) {
    final l10n = context.l10n;
    final current = answer != null && answerFits(question.fieldType, answer!) ? answer : null;

    switch (question.fieldType) {
      case FieldType.singleChoice:
        final selected = current is ChoiceAnswer ? current.optionIds : const <int>{};
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in question.options)
              ChoiceChip(
                label: Text(option.label),
                selected: selected.contains(option.id),
                onSelected: (on) => onChanged(on ? ChoiceAnswer({option.id}) : null),
              ),
          ],
        );

      case FieldType.multiChoice:
        final selected = current is ChoiceAnswer ? current.optionIds : const <int>{};
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in question.options)
              FilterChip(
                label: Text(option.label),
                selected: selected.contains(option.id),
                onSelected: (on) {
                  final next = {...selected};
                  on ? next.add(option.id) : next.remove(option.id);
                  onChanged(next.isEmpty ? null : ChoiceAnswer(next));
                },
              ),
          ],
        );

      case FieldType.boolean:
        final value = current is BoolAnswer ? current.value : null;
        return Wrap(
          spacing: 8,
          children: [
            for (final (option, label) in [(true, l10n.formYes), (false, l10n.formNo)])
              ChoiceChip(
                label: Text(label),
                selected: value == option,
                onSelected: (on) => onChanged(on ? BoolAnswer(option) : null),
              ),
          ],
        );

      case FieldType.number:
        final unit = question.unit;
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Semantics(
            label: question.label,
            child: TextFormField(
              initialValue: current is NumberAnswer ? current.raw : null,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: question.placeholder ?? '0',
                suffixText: unit == null ? null : unitLabel(l10n, unit),
                errorText: errorText,
              ),
              onChanged: (v) => onChanged(v.trim().isEmpty ? null : NumberAnswer(v)),
            ),
          ),
        );

      case FieldType.text:
      case FieldType.textarea:
        final multiline = question.fieldType == FieldType.textarea;
        return Semantics(
          label: question.label,
          child: TextFormField(
            initialValue: current is TextAnswer ? current.text : null,
            minLines: multiline ? 3 : 1,
            maxLines: multiline ? 8 : 1,
            maxLength: multiline ? AnswerLimits.textareaMax : AnswerLimits.textMax,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            keyboardType: multiline ? TextInputType.multiline : TextInputType.text,
            textInputAction: multiline ? TextInputAction.newline : TextInputAction.next,
            decoration: InputDecoration(
              hintText: question.placeholder,
              errorText: errorText,
              counterText: '', // limit is enforced; no counter clutter
            ),
            onChanged: (v) => onChanged(v.trim().isEmpty ? null : TextAnswer(v)),
          ),
        );

      case FieldType.date:
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: DateField(
            value: current is DateAnswer ? current.date : null,
            label: null,
            errorText: errorText,
            firstDate: DateTime(1900),
            lastDate: DateTime(2100, 12, 31),
            onChanged: (d) => onChanged(d == null ? null : DateAnswer(d)),
          ),
        );
    }
  }
}
