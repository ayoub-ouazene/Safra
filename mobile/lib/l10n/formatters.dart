import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

String localizedDate(BuildContext context, DateTime value) =>
    MaterialLocalizations.of(context).formatMediumDate(value.toLocal());

String localizedShortDate(BuildContext context, DateTime value) =>
    MaterialLocalizations.of(context).formatShortDate(value.toLocal());

String localizedDateTime(BuildContext context, DateTime value) {
  final local = value.toLocal();
  final material = MaterialLocalizations.of(context);
  return '${material.formatMediumDate(local)} ${material.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

String numberLocale(BuildContext context) {
  final language = Localizations.localeOf(context).languageCode;
  return language == 'ar' ? 'ar_DZ' : language;
}

String localizedNumber(BuildContext context, num value) =>
    NumberFormat.decimalPattern(numberLocale(context)).format(value);

String localizedDzd(BuildContext context, String amount) =>
    '$amount ${Localizations.localeOf(context).languageCode == 'ar' ? 'دج' : 'DZD'}';
