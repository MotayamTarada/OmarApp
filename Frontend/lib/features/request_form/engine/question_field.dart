import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/enum_labels.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/theme_context.dart';
import '../../../models/form_answer.dart';
import '../../../models/question.dart';
import '../../catalog/widgets/service_grid.dart';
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
          style: text.titleLarge?.copyWith(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        if (question.helpText != null) ...[
          const SizedBox(height: 4),
          Text(
            question.helpText!,
            style: text.bodySmall?.copyWith(color: context.palette.textMuted),
          ),
        ],
        if (question.fieldType == FieldType.multiChoice && question.helpText == null) ...[
          const SizedBox(height: 4),
          Text(Localizations.localeOf(context).languageCode == 'de'
              ? 'Mehrfachauswahl möglich' : 'Select all that apply',
              style: text.bodySmall?.copyWith(color: context.palette.textMuted)),
        ],
        const SizedBox(height: 12),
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
      case FieldType.multiChoice:
        final selected = current is ChoiceAnswer ? current.optionIds : const <int>{};
        final multiple = question.fieldType == FieldType.multiChoice;
        final material = question.category == QuestionCategory.material;
        return LayoutBuilder(
          builder: (context, constraints) {
            final stacked = !multiple && !material;
            final columns = material ? 1 : (multiple
                ? (constraints.maxWidth >= 540 ? 2 : 1)
                : (constraints.maxWidth >= 600 ? question.options.length.clamp(1, 4) : 2));
            return ResponsiveGrid(
              columns: columns,
              spacing: 8,
              children: [
                for (final option in question.options)
                  _OptionCard(
                    label: option.label,
                    icon: _optionIcon(option.label, material),
                    stacked: stacked,
                    multiple: multiple,
                    selected: selected.contains(option.id),
                    onTap: () {
                      final next = multiple ? {...selected} : <int>{};
                      if (selected.contains(option.id)) {
                        next.remove(option.id);
                      } else {
                        next.add(option.id);
                      }
                      onChanged(next.isEmpty ? null : ChoiceAnswer(next));
                    },
                  ),
              ],
            );
          },
        );

      case FieldType.boolean:
        final value = current is BoolAnswer ? current.value : null;
        return Wrap(
          spacing: 8,
          children: [
            for (final (option, label) in [(true, l10n.formYes), (false, l10n.formNo)])
              ChoiceChip(
                label: Text(label),
                shape: const StadiumBorder(),
                selected: value == option,
                onSelected: (on) => onChanged(on ? BoolAnswer(option) : null),
              ),
          ],
        );

      case FieldType.number:
        final unit = question.unit;
        return _NumberInput(
          question: question,
          value: current is NumberAnswer ? current.raw : '',
          unit: unit == null ? null : unitLabel(l10n, unit),
          error: errorText,
          onChanged: (value) => onChanged(value.trim().isEmpty ? null : NumberAnswer(value)),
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


IconData _optionIcon(String label, bool material) {
  final name = label.toLowerCase();
  if (name.contains('steckdose')) return Icons.electrical_services_outlined;
  if (name.contains('beleuchtung')) return Icons.lightbulb_outline;
  if (name.contains('prüfung')) return Icons.fact_check_outlined;
  if (name.contains('installation')) return Icons.bolt_outlined;
  if (name.contains('sicherung')) return Icons.inventory_2_outlined;
  if (name.contains('anlage')) return Icons.settings_outlined;
  if (name.contains('haus')) return Icons.home_work_outlined;
  if (name.contains('wohnung')) return Icons.apartment_outlined;
  if (name.contains('gewerbe')) return Icons.storefront_outlined;
  if (name.contains('putz')) return Icons.view_in_ar_outlined;
  if (name.contains('beratung') || name.contains('nicht')) return Icons.help_outline;
  return material ? Icons.inventory_2_outlined : Icons.build_outlined;
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.label, required this.icon, required this.stacked,
    required this.multiple, required this.selected, required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool stacked;
  final bool multiple;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final side = BorderSide(
      color: selected ? p.text : p.borderStrong,
      width: selected ? 2 : 1,
    );
    final indicator = Icon(
      multiple
          ? (selected ? Icons.check_box_outlined : Icons.check_box_outline_blank)
          : (selected ? Icons.radio_button_checked : Icons.radio_button_off),
      size: 17,
      color: p.text,
    );
    final symbol = Icon(icon, size: 20, color: p.text);
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: !multiple,
      child: Material(
        color: selected ? p.accentSoft : p.surfaceRaised,
        shape: stacked
            ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: side)
            : StadiumBorder(side: side),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: stacked
                  ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      symbol, const SizedBox(height: 6),
                      Text(label, textAlign: TextAlign.center),
                      const SizedBox(height: 4), indicator,
                    ])
                  : Row(children: [
                      symbol, const SizedBox(width: 10),
                      Expanded(child: Text(label)),
                      const SizedBox(width: 6), indicator,
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _NumberInput extends StatefulWidget {
  const _NumberInput({
    required this.question, required this.value, required this.unit,
    required this.error, required this.onChanged,
  });

  final Question question;
  final String value;
  final String? unit;
  final String? error;
  final ValueChanged<String> onChanged;

  @override
  State<_NumberInput> createState() => _NumberInputState();
}

class _NumberInputState extends State<_NumberInput> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_NumberInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.value) _controller.text = widget.value;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _adjust(int delta) {
    final current = int.tryParse(_controller.text) ?? 0;
    final candidate = current + delta;
    if (candidate < (widget.question.minValue ?? 0) ||
        candidate > (widget.question.maxValue ?? double.infinity)) return;
    _controller.text = '$candidate';
    widget.onChanged(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final pieces = widget.question.unit == QuantityUnit.pieces;
    final german = Localizations.localeOf(context).languageCode == 'de';
    return Semantics(
      label: widget.question.label,
      child: TextFormField(
        controller: _controller,
        keyboardType: TextInputType.numberWithOptions(decimal: !pieces),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          filled: true,
          fillColor: context.palette.surfaceRaised,
          hintText: widget.question.placeholder ?? '0',
          suffixText: widget.unit,
          errorText: widget.error,
          prefixIcon: pieces ? IconButton(
            tooltip: german ? 'Menge verringern' : 'Decrease quantity',
            onPressed: () => _adjust(-1), icon: const Icon(Icons.remove),
          ) : const Icon(Icons.straighten_outlined, size: 18),
          suffixIcon: pieces ? IconButton(
            tooltip: german ? 'Menge erhöhen' : 'Increase quantity',
            onPressed: () => _adjust(1), icon: const Icon(Icons.add),
          ) : null,
        ),
        onChanged: widget.onChanged,
      ),
    );
  }
}
