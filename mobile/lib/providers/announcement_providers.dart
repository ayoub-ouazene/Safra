import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_config.dart';
import '../data/models/announcement_models.dart';
import 'api_providers.dart';

final tripAnnouncementsProvider =
    FutureProvider.family<List<TripAnnouncement>, String>((ref, tripId) async {
      if (!ApiConfig.useApi) return const [];
      return ref.watch(announcementsRepositoryProvider).listForTrip(tripId);
    });
