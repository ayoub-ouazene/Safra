import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/search/domain/trip_search_filters.dart';
import 'package:mobile/features/shared/domain/repositories.dart';

void main() {
  test('filters serialize and reset deterministically', () {
    const filters = TripSearchFilters(
      departureWilayaCode: '16',
      maxPriceDzd: 20000,
      sort: TripSort.priceLowToHigh,
    );
    final restored = TripSearchFilters.fromJson(filters.toJson());
    expect(restored.departureWilayaCode, '16');
    expect(restored.maxPriceDzd, 20000);
    expect(restored.sort, TripSort.priceLowToHigh);
    expect(const TripSearchFilters().toJson()['available_only'], true);
  });

  test('copyWith clears nullable filters', () {
    const filters = TripSearchFilters(
      categoryCode: 'sahara',
      minDurationDays: 2,
    );
    final cleared = filters.copyWith(categoryCode: null, minDurationDays: null);
    expect(cleared.categoryCode, isNull);
    expect(cleared.minDurationDays, isNull);
  });
}
