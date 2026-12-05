import 'package:flutter/material.dart';

import '../../core/formatting.dart';
import '../../core/l10n/enum_labels.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/question.dart';
import '../../models/service_request.dart';

/// Status of a request: tone and icon per workflow step, always with the label.
class RequestStatusChip extends StatelessWidget {
  const RequestStatusChip({super.key, required this.status, this.dense = false});

  final RequestStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final (tone, icon) = requestStatusStyle(status);
    return StatusChip(label: statusLabel(context.l10n, status), tone: tone, icon: icon, dense: dense);
  }
}

/// Tone and icon of each request status (chips, timeline, dashboard bars).
(StatusTone, IconData) requestStatusStyle(RequestStatus status) => switch (status) {
      RequestStatus.neu => (StatusTone.brand, Icons.fiber_new_rounded),
      RequestStatus.angebotErstellt => (StatusTone.violet, Icons.request_quote_rounded),
      RequestStatus.angenommen => (StatusTone.info, Icons.handshake_rounded),
      RequestStatus.geplant => (StatusTone.accent, Icons.event_available_rounded),
      RequestStatus.inArbeit => (StatusTone.progress, Icons.construction_rounded),
      RequestStatus.abgeschlossen => (StatusTone.success, Icons.check_circle_rounded),
      RequestStatus.storniert || RequestStatus.unknown => (StatusTone.neutral, Icons.cancel_rounded),
    };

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
