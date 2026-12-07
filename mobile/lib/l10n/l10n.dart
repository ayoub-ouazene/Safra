import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

extension SafraLocalizations on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? lookupAppLocalizations(const Locale('en'));
}
