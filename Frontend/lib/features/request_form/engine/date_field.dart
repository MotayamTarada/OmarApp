import 'package:flutter/material.dart';

import '../../../core/formatting.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/theme_context.dart';

/// Tap-to-pick date field (German calendar), with an optional clear button.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.label,
    this.errorText,
    this.allowClear = true,
    this.selectableDay,
  });

  /// Optional filter for the calendar (e.g. no Sundays).
  final bool Function(DateTime day)? selectableDay;

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;
  final String? label;
  final String? errorText;
  final bool allowClear;

  Future<void> _pick(BuildContext context) async {
    var initial = value ?? today();
    if (initial.isBefore(firstDate)) initial = firstDate;
    if (initial.isAfter(lastDate)) initial = lastDate;
    final filter = selectableDay;
    // The initial day must be selectable, or the picker asserts.
    while (filter != null && !filter(initial) && initial.isBefore(lastDate)) {
      initial = initial.add(const Duration(days: 1));
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
      selectableDayPredicate: filter,
    );
    if (picked != null) onChanged(DateTime(picked.year, picked.month, picked.day));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = value == null ? l10n.formChooseDate : formatDate(value!);
    return Semantics(
      container: true,
      button: true,
      label: label,
      value: value == null ? null : formatDate(value!),
      child: InkWell(
        onTap: () => _pick(context),
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(
            labelText: label,
            errorText: errorText,
            prefixIcon: const Icon(Icons.calendar_today_outlined),
            suffixIcon: value != null && allowClear
                ? IconButton(
                    tooltip: l10n.formClearDate,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => onChanged(null),
                  )
                : null,
          ),
          child: Text(
            text,
            style: TextStyle(
              color: value == null ? context.palette.textMuted : context.palette.text,
            ),
          ),
        ),
      ),
    );
  }
}
