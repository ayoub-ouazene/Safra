import 'package:dio/dio.dart';

import '../models/announcement_models.dart';

class AnnouncementsRepository {
  const AnnouncementsRepository(this._dio);

  final Dio _dio;

  Future<List<TripAnnouncement>> listForTrip(String tripId) async {
    final response = await _dio.get<List<dynamic>>(
      '/trips/$tripId/announcements',
    );
    return response.data!
        .map((item) => TripAnnouncement.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }
}
