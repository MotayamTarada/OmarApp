import 'package:flutter/material.dart';

import '../../core/formatting.dart';
import '../../core/l10n/enum_labels.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../models/question.dart';
import '../../models/service_request.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      RequestStatus.neu => (BrovialColors.yellow, BrovialColors.black),
      RequestStatus.angebotErstellt => (BrovialColors.yellowLight, BrovialColors.black),
      RequestStatus.angenommen ||
      RequestStatus.geplant ||
      RequestStatus.inArbeit =>
        (BrovialColors.graphite, BrovialColors.white),
      RequestStatus.abgeschlossen => (BrovialColors.black, BrovialColors.white),
      RequestStatus.storniert || RequestStatus.unknown => (BrovialColors.grey200, BrovialColors.grey700),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        statusLabel(context.l10n, status),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// German display text for a stored answer: "42,5 m²", "Ja", "15.01.2027",
/// "Wände, Decken", or the text itself.
String formatSubmittedAnswer(AppLocalizations l10n, SubmittedAnswer answer) {
  if (answer.options.isNotEmpty) return answer.options.join(', ');
  final value = answer.value;
  switch (answer.fieldType) {
    case FieldType.number:
      if (value is num) {
        final unit = answer.unit;
        return unit == null ? formatNumber(value) : '${formatNumber(value)} ${unitLabel(l10n, unit)}';
      }
    case FieldType.boolean:
      if (value is bool) return value ? l10n.formYes : l10n.formNo;
    case FieldType.date:
      if (value is String) {
        final date = DateTime.tryParse(value);
        if (date != null) return formatDate(date);
      }
    default:
      if (value is String) return value;
  }
  return value?.toString() ?? '–';
}
