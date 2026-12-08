import 'package:dio/dio.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/notification_models.dart';

class NotificationsRepository {
  const NotificationsRepository(this._dio, {this.cache});

  final Dio _dio;
  final OfflineCacheService? cache;

  Future<String> registerDevice({
    required String fcmToken,
    required String platform,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/me/push-devices',
      data: {'fcm_token': fcmToken, 'platform': platform},
    );
    return response.data!['id'] as String;
  }

  Future<void> revokeDevice(String deviceId) async {
    await _dio.delete<void>('/me/push-devices/$deviceId');
  }

  Future<List<AppNotification>> list({bool unreadOnly = false}) async {
    Future<dynamic> remote() async => (await _dio.get<List<dynamic>>(
      '/me/notifications',
      queryParameters: {'unread_only': unreadOnly},
    )).data!;
    final List<dynamic> payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'notifications',
            scopeKey: unreadOnly ? 'unread' : 'all',
            remote: remote,
            validate: (value) {
              for (final item in value as List) {
                AppNotification.fromJson(item as Map<String, dynamic>);
              }
            },
          ) as List<dynamic>;
    return payload
        .map((item) => AppNotification.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<AppNotification> markRead(String notificationId) async {
    cache?.guardMutation();
    final response = await _dio.patch<Map<String, dynamic>>(
      '/me/notifications/$notificationId/read',
    );
    await cache?.invalidateCollections(['notifications']);
    return AppNotification.fromJson(response.data!);
  }

  Future<int> markAllRead() async {
    cache?.guardMutation();
    final response = await _dio.post<Map<String, dynamic>>(
      '/me/notifications/read-all',
    );
    await cache?.invalidateCollections(['notifications']);
    return (response.data!['updated_count'] as num).toInt();
  }
}
