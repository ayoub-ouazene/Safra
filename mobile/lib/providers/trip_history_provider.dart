import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/trip_history_models.dart';
import 'api_providers.dart';
import 'offline_cache_providers.dart';

final tripHistoryProvider = FutureProvider.autoDispose<TripHistoryPage>((ref) {
  ref.watch(offlineAccountProvider);
  ref.watch(cacheCollectionRevisionProvider('traveler_trip_history'));
  return ref.watch(reservationsRepositoryProvider).listTripHistory();
});
