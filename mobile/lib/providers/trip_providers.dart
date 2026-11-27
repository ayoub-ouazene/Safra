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
