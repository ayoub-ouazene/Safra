import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_config.dart';
import '../data/models/reservation_models.dart';
import 'api_providers.dart';

final reservationDetailsProvider =
    FutureProvider.family<ReservationDetails?, String>((ref, id) async {
      if (!ApiConfig.useApi) return null;
      return ref.watch(reservationsRepositoryProvider).getDetails(id);
    });
