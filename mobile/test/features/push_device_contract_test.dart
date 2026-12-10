import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';

void main() {
  test('push registration sends the token schema accepted by the API', () async {
    final dio = Dio();
    RequestOptions? request;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: {'id': 'registered-device'},
            ),
          );
        },
      ),
    );

    final id = await NotificationsRepository(dio).registerDevice(
      fcmToken: 'test-fcm-token',
      platform: 'android',
    );

    expect(id, 'registered-device');
    expect(request!.method, 'PUT');
    expect(request!.path, '/me/push-devices');
    expect(request!.data, {
      'fcm_token': 'test-fcm-token',
      'platform': 'android',
    });
  });
}
