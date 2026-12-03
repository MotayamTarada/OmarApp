import '../../models/question.dart';
import '../../models/service_request.dart';
import 'app_localizations.dart';

/// German labels for model enums.

String fieldTypeLabel(AppLocalizations l10n, FieldType type) => switch (type) {
      FieldType.singleChoice => l10n.fieldTypeSingleChoice,
      FieldType.multiChoice => l10n.fieldTypeMultiChoice,
      FieldType.number => l10n.fieldTypeNumber,
      FieldType.text => l10n.fieldTypeText,
      FieldType.textarea => l10n.fieldTypeTextarea,
      FieldType.boolean => l10n.fieldTypeBoolean,
      FieldType.date => l10n.fieldTypeDate,
    };

String unitLabel(AppLocalizations l10n, QuantityUnit unit) => switch (unit) {
      QuantityUnit.squareMeters => l10n.unitSquareMeters,
      QuantityUnit.meters => l10n.unitMeters,
      QuantityUnit.pieces => l10n.unitPieces,
    };

String statusLabel(AppLocalizations l10n, RequestStatus status) => switch (status) {
      RequestStatus.neu => l10n.statusNeu,
      RequestStatus.angebotErstellt => l10n.statusAngebotErstellt,
      RequestStatus.angenommen => l10n.statusAngenommen,
      RequestStatus.geplant => l10n.statusGeplant,
      RequestStatus.inArbeit => l10n.statusInArbeit,
      RequestStatus.abgeschlossen => l10n.statusAbgeschlossen,
      RequestStatus.storniert => l10n.statusStorniert,
      RequestStatus.unknown => l10n.statusUnknown,
    };
