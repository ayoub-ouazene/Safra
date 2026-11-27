import 'package:dio/dio.dart';

import '../models/notification_models.dart';

class NotificationsRepository {
  const NotificationsRepository(this._dio);

  final Dio _dio;

  Future<List<AppNotification>> list({bool unreadOnly = false}) async {
    final response = await _dio.get<List<dynamic>>(
      '/me/notifications',
      queryParameters: {'unread_only': unreadOnly},
    );
    return response.data!
        .map((item) => AppNotification.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<AppNotification> markRead(String notificationId) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/me/notifications/$notificationId/read',
    );
    return AppNotification.fromJson(response.data!);
  }

  Future<int> markAllRead() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/me/notifications/read-all',
    );
    return (response.data!['updated_count'] as num).toInt();
  }
}
