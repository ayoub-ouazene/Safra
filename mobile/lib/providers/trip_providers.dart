import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_config.dart';
import '../data/models/trip_models.dart';
import 'api_providers.dart';

final publicTripsProvider = FutureProvider<List<TripSearchResult>>((ref) async {
  if (!ApiConfig.useApi) return const [];
  return ref
      .watch(tripsRepositoryProvider)
      .listPublicTrips(availableOnly: true);
});

final searchTripsProvider =
    FutureProvider.family<List<TripSearchResult>, Map<String, String>>((
      ref,
      filters,
    ) async {
      if (!ApiConfig.useApi) return const [];
      return ref
          .watch(tripsRepositoryProvider)
          .listPublicTrips(
            departureWilayaCode: filters['departure'],
            categoryCode: filters['category'],
            durationDays: int.tryParse(filters['duration'] ?? ''),
            minPriceDzd: filters['min_price_dzd'],
            maxPriceDzd: filters['max_price_dzd'],
            availableOnly: true,
          );
    });

final tripDetailsProvider = FutureProvider.family<Trip?, String>((
  ref,
  tripId,
) async {
  if (!ApiConfig.useApi) return null;
  return ref.watch(tripsRepositoryProvider).getTrip(tripId);
});
