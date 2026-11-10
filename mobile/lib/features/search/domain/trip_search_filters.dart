import 'package:flutter/foundation.dart';

import '../../shared/domain/repositories.dart';

@immutable
class TripSearchFilters {
  const TripSearchFilters({
    this.departureWilayaCode,
    this.destinationWilayaCode,
    this.earliestDate,
    this.minDurationDays,
    this.maxDurationDays,
    this.categoryCode,
    this.minPriceDzd,
    this.maxPriceDzd,
    this.availableOnly = true,
    this.sort = TripSort.earliest,
    this.query,
  });
  final String? departureWilayaCode, destinationWilayaCode, categoryCode, query;
  final DateTime? earliestDate;
  final int? minDurationDays, maxDurationDays;
  final double? minPriceDzd, maxPriceDzd;
  final bool availableOnly;
  final TripSort sort;
  TripSearchFilters copyWith({
    Object? departureWilayaCode = _unset,
    Object? destinationWilayaCode = _unset,
    Object? earliestDate = _unset,
    Object? minDurationDays = _unset,
    Object? maxDurationDays = _unset,
    Object? categoryCode = _unset,
    Object? minPriceDzd = _unset,
    Object? maxPriceDzd = _unset,
    bool? availableOnly,
    TripSort? sort,
    Object? query = _unset,
  }) => TripSearchFilters(
    departureWilayaCode: identical(departureWilayaCode, _unset)
        ? this.departureWilayaCode
        : departureWilayaCode as String?,
    destinationWilayaCode: identical(destinationWilayaCode, _unset)
        ? this.destinationWilayaCode
        : destinationWilayaCode as String?,
    earliestDate: identical(earliestDate, _unset)
        ? this.earliestDate
        : earliestDate as DateTime?,
    minDurationDays: identical(minDurationDays, _unset)
        ? this.minDurationDays
        : minDurationDays as int?,
    maxDurationDays: identical(maxDurationDays, _unset)
        ? this.maxDurationDays
        : maxDurationDays as int?,
    categoryCode: identical(categoryCode, _unset)
        ? this.categoryCode
        : categoryCode as String?,
    minPriceDzd: identical(minPriceDzd, _unset)
        ? this.minPriceDzd
        : minPriceDzd as double?,
    maxPriceDzd: identical(maxPriceDzd, _unset)
        ? this.maxPriceDzd
        : maxPriceDzd as double?,
    availableOnly: availableOnly ?? this.availableOnly,
    sort: sort ?? this.sort,
    query: identical(query, _unset) ? this.query : query as String?,
  );
  Map<String, dynamic> toJson() => {
    'departure_wilaya_code': departureWilayaCode,
    'destination_wilaya_code': destinationWilayaCode,
    'earliest_date': earliestDate?.toIso8601String(),
    'min_duration_days': minDurationDays,
    'max_duration_days': maxDurationDays,
    'category_code': categoryCode,
    'min_price_dzd': minPriceDzd,
    'max_price_dzd': maxPriceDzd,
    'available_only': availableOnly,
    'sort': sort.name,
    'query': query,
  };
  factory TripSearchFilters.fromJson(Map<String, dynamic> j) =>
      TripSearchFilters(
        departureWilayaCode: j['departure_wilaya_code'] as String?,
        destinationWilayaCode: j['destination_wilaya_code'] as String?,
        earliestDate: j['earliest_date'] == null
            ? null
            : DateTime.parse(j['earliest_date'] as String),
        minDurationDays: j['min_duration_days'] as int?,
        maxDurationDays: j['max_duration_days'] as int?,
        categoryCode: j['category_code'] as String?,
        minPriceDzd: (j['min_price_dzd'] as num?)?.toDouble(),
        maxPriceDzd: (j['max_price_dzd'] as num?)?.toDouble(),
        availableOnly: j['available_only'] as bool? ?? true,
        query: j['query'] as String?,
        sort: TripSort.values.firstWhere(
          (x) => x.name == j['sort'],
          orElse: () => TripSort.earliest,
        ),
      );
  static const _unset = Object();
}
