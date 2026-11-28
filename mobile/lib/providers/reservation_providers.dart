import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/reservation_models.dart';
import 'api_providers.dart';

final myReservationsProvider = FutureProvider<List<ReservationListItem>>((
  ref,
) async {
  return ref.watch(reservationsRepositoryProvider).listMine();
});
