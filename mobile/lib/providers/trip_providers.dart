import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_config.dart';
import '../data/models/trip_models.dart';
import 'api_providers.dart';

final exploreTripsProvider =
    FutureProvider.family<TripSearchPage, ExploreQuery>((ref, query) async {
      if (!ApiConfig.useApi) {
        return const TripSearchPage(
          items: [],
          total: 0,
          limit: 20,
          offset: 0,
          hasMore: false,
        );
      }
      return ref
          .watch(tripsRepositoryProvider)
          .listPublicTrips(
            query: query.text.isEmpty ? null : query.text,
            departureWilayaCode: query.departureCode,
            destinationWilayaCode: query.destinationCode,
            categoryCode: query.categoryCode,
            minPriceDzd: query.minPrice,
            maxPriceDzd: query.maxPrice,
            durationDays: query.durationDays,
            sortBy: query.sortBy,
            availableOnly: true,
            futureOnly: true,
            limit: query.limit,
            offset: query.offset,
          );
    });

class ExploreQuery {
  const ExploreQuery({
    this.text = '',
    this.departureCode,
    this.destinationCode,
    this.categoryCode,
    this.minPrice,
    this.maxPrice,
    this.durationDays,
    this.sortBy = 'starts_soon',
    this.limit = 20,
    this.offset = 0,
  });
  final String text;
  final String? departureCode;
  final String? destinationCode;
  final String? categoryCode;
  final String? minPrice;
  final String? maxPrice;
  final int? durationDays;
  final String sortBy;
  final int limit;
  final int offset;

  @override
  bool operator ==(Object other) =>
      other is ExploreQuery &&
      text == other.text &&
      departureCode == other.departureCode &&
      destinationCode == other.destinationCode &&
      categoryCode == other.categoryCode &&
      minPrice == other.minPrice &&
      maxPrice == other.maxPrice &&
      durationDays == other.durationDays &&
      sortBy == other.sortBy &&
      limit == other.limit &&
      offset == other.offset;

  @override
  int get hashCode => Object.hash(
    text,
    departureCode,
    destinationCode,
    categoryCode,
    minPrice,
    maxPrice,
    durationDays,
    sortBy,
    limit,
    offset,
  );
}

final tripDetailsProvider = FutureProvider.family<Trip?, String>((
  ref,
  tripId,
) async {
  if (!ApiConfig.useApi) return null;
  return ref.watch(tripsRepositoryProvider).getTrip(tripId);
});
