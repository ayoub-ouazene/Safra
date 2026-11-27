import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_config.dart';
import '../data/models/reservation_models.dart';
import 'api_providers.dart';

final myReservationsProvider = FutureProvider<List<ReservationListItem>>((
  ref,
) async {
  if (!ApiConfig.useApi) return const [];
  return ref.watch(reservationsRepositoryProvider).listMine();
});
