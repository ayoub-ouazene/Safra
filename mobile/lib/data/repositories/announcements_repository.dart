import 'package:dio/dio.dart';

import '../models/announcement_models.dart';
import '../../core/storage/offline_cache_service.dart';

class AnnouncementsRepository {
  const AnnouncementsRepository(this._dio, {this.cache});

  final Dio _dio;
  final OfflineCacheService? cache;

  Future<List<TripAnnouncement>> listForTrip(String tripId) async {
    Future<List<dynamic>> remote() async =>
        (await _dio.get<List<dynamic>>('/trips/$tripId/announcements')).data!;
    final List<dynamic> payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'traveler_announcements',
            scopeKey: tripId,
            remote: remote,
            validate: (value) {
              for (final item in value as List) {
                TripAnnouncement.fromJson(item as Map<String, dynamic>);
              }
            },
          ) as List<dynamic>;
    return payload
        .map((item) => TripAnnouncement.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }
}
