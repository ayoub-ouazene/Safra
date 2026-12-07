import 'package:dio/dio.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/notification_models.dart';

class NotificationsRepository {
  const NotificationsRepository(this._dio, {this.cache});

  final Dio _dio;
  final OfflineCacheService? cache;

  Future<List<AppNotification>> list({bool unreadOnly = false}) async {
    Future<dynamic> remote() async => (await _dio.get<List<dynamic>>(
      '/me/notifications',
      queryParameters: {'unread_only': unreadOnly},
    )).data!;
    final payload = cache == null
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
    cache?.invalidateCollections(['notifications']);
    return AppNotification.fromJson(response.data!);
  }

  Future<int> markAllRead() async {
    cache?.guardMutation();
    final response = await _dio.post<Map<String, dynamic>>(
      '/me/notifications/read-all',
    );
    cache?.invalidateCollections(['notifications']);
    return (response.data!['updated_count'] as num).toInt();
  }
}
