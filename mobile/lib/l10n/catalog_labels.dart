import 'package:flutter/widgets.dart';

import 'l10n.dart';

String wilayaName(BuildContext context, Map<String, dynamic> item) {
  final language = Localizations.localeOf(context).languageCode;
  final field = switch (language) {
    'ar' => 'nameAr',
    'fr' => 'nameFr',
    _ => 'name',
  };
  return (item[field] ?? item['name']) as String;
}

String tripCategoryName(BuildContext context, String code) {
  final l10n = context.l10n;
  return switch (code) {
    'sahara' => l10n.tripCategorySahara,
    'hiking' => l10n.tripCategoryHiking,
    'camping' => l10n.tripCategoryCamping,
    'cultural' => l10n.tripCategoryCultural,
    'beach' => l10n.tripCategoryBeach,
    'family' => l10n.tripCategoryFamily,
    'school' => l10n.tripCategorySchool,
    'others' => l10n.tripCategoryOthers,
    _ => code,
  };
}
