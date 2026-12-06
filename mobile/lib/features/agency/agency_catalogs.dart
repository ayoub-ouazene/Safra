import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/translation_lookup.dart';

class AgencyCatalogOption {
  const AgencyCatalogOption({
    required this.code,
    required this.label,
    this.labelFr,
    this.labelAr,
  });

  final String code;
  final String label;
  final String? labelFr;
  final String? labelAr;

  String localizedLabel(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'fr' => labelFr ?? translateUi(context, label),
        'ar' => labelAr ?? translateUi(context, label),
        _ => label,
      };
}

Future<List<AgencyCatalogOption>> loadWilayas() async {
  final raw = await rootBundle.loadString('assets/data/wilayas.json');
  final payload = jsonDecode(raw) as Map<String, dynamic>;
  final entries = payload['wilayas'] as List<dynamic>;
  return entries
      .map((entry) {
        final item = entry as Map<String, dynamic>;
        return AgencyCatalogOption(
          code: item['code'] as String,
          label: item['name'] as String,
          labelFr: item['nameFr'] as String?,
          labelAr: item['nameAr'] as String?,
        );
      })
      .toList(growable: false);
}

Future<List<AgencyCatalogOption>> loadTripCategories() async {
  final raw = await rootBundle.loadString('assets/data/trip_categories.json');
  final payload = jsonDecode(raw) as Map<String, dynamic>;
  final entries = payload['categories'] as List<dynamic>;
  return entries
      .map((entry) {
        final item = entry as Map<String, dynamic>;
        final code = item['code'] as String;
        return AgencyCatalogOption(code: code, label: _categoryLabel(code));
      })
      .toList(growable: false);
}

String _categoryLabel(String code) {
  return code
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}
