import 'package:dio/dio.dart';

import '../models/notification_models.dart';

class NotificationsRepository {
  const NotificationsRepository(this._dio);

  final Dio _dio;

  Future<String> registerDevice({
    required String installationId,
    required String platform,
    required String locale,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/me/push-devices',
      data: {
        'firebase_installation_id': installationId,
        'platform': platform,
        'locale': locale,
      },
    );
    return response.data!['id'] as String;
  }

  Future<void> revokeDevice(String deviceId) async {
    await _dio.delete<void>('/me/push-devices/$deviceId');
  }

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
