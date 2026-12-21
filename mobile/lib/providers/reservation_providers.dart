import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/reservation_models.dart';
import 'api_providers.dart';

final myReservationsProvider = FutureProvider<List<ReservationListItem>>((
  ref,
) async {
  return ref.watch(reservationsRepositoryProvider).listMine();
});

final reservationPassesProvider = FutureProvider.autoDispose
    .family<ReservationPasses, String>((ref, reservationId) async {
      return ref.watch(reservationsRepositoryProvider).getPasses(reservationId);
    });
