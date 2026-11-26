import 'dart:convert';

import 'package:flutter/services.dart';

class AgencyCatalogOption {
  const AgencyCatalogOption({required this.code, required this.label});

  final String code;
  final String label;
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
