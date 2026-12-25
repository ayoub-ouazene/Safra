import '../agency_trip_price.dart';

/// Explicit navigation data; never creates or publishes a trip automatically.
class PricingDraftSeed {
  const PricingDraftSeed(this.price, this.capacity);
  final String price;
  final int capacity;
}

/// Reuse the trip editor's locale-aware, exact decimal parser.
String? pricingAmount(String text, String language, {num max = 1000000000}) {
  final parsed = parseTripPrice(text, language).amount;
  if (parsed == null || num.parse(parsed) > max) return null;
  return parsed;
}

int? pricingCount(String text, {int max = 500}) {
  final normalized = text.trim().replaceAllMapped(
    RegExp('[\u0660-\u0669\u06f0-\u06f9]'),
    (m) {
      final code = m[0]!.codeUnitAt(0);
      return '${code - (code >= 0x06f0 ? 0x06f0 : 0x0660)}';
    },
  );
  if (!RegExp(r'^\d{1,4}$').hasMatch(normalized)) return null;
  final n = int.parse(normalized);
  return n >= 1 && n <= max ? n : null;
}

class PricingCost {
  const PricingCost(this.name, this.basis, this.unitCost, this.quantity);
  final String name;
  final String basis;
  final String unitCost;
  final int quantity;
  Map<String, dynamic> toJson() => {
    'name': name,
    'basis': basis,
    'unit_cost': unitCost,
    'quantity': quantity,
  };
}

class PricingScenario {
  PricingScenario.fromJson(Map<String, dynamic> json)
    : travelers = json['travelers'] as int,
      revenue = json['revenue'] as String,
      totalCost = json['total_cost'] as String,
      profit = json['profit'] as String,
      reserve = json['reserve'] as String,
      fees = json['fees'] as String,
      suggestedPrice = json['suggested_price'] as String;
  final int travelers;
  final String revenue, totalCost, profit, reserve, fees, suggestedPrice;
}

class PricingEstimate {
  PricingEstimate.fromJson(Map<String, dynamic> json)
    : suggestedPrice = json['suggested_price'] as String,
      sellingPrice = json['selling_price'] as String,
      fixedCost = json['fixed_cost'] as String,
      variableCost = json['variable_cost_per_traveler'] as String,
      breakEvenTravelers = json['break_even_travelers'] as int?,
      targetTravelers = json['target_travelers'] as int?,
      current = PricingScenario.fromJson(
        json['current'] as Map<String, dynamic>,
      ),
      scenarios = (json['scenarios'] as List)
          .map((e) => PricingScenario.fromJson(e as Map<String, dynamic>))
          .toList(),
      warnings = List<String>.from(json['warnings'] as List);
  final String suggestedPrice, sellingPrice, fixedCost, variableCost;
  final int? breakEvenTravelers, targetTravelers;
  final PricingScenario current;
  final List<PricingScenario> scenarios;
  final List<String> warnings;
}
