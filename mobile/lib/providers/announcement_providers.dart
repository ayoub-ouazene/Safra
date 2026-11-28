import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/announcement_models.dart';
import 'api_providers.dart';

final tripAnnouncementsProvider = FutureProvider.autoDispose
    .family<List<TripAnnouncement>, String>((ref, tripId) async {
      return ref.watch(announcementsRepositoryProvider).listForTrip(tripId);
    });
