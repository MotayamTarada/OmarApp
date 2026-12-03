import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// German UI texts from lib/core/l10n/app_de.arb.
  AppLocalizations get l10n => AppLocalizations.of(this);
}
