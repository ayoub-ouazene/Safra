import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';
import 'package:mobile/features/notifications/push_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/session_backend.dart';

class _Messaging extends Fake implements FirebaseMessaging {
  _Messaging(this.events);

  final List<String> events;

  @override
  Future<NotificationSettings> getNotificationSettings() async =>
      const NotificationSettings(
        authorizationStatus: AuthorizationStatus.authorized,
        alert: AppleNotificationSetting.enabled,
        announcement: AppleNotificationSetting.notSupported,
        badge: AppleNotificationSetting.enabled,
        carPlay: AppleNotificationSetting.notSupported,
        lockScreen: AppleNotificationSetting.enabled,
        notificationCenter: AppleNotificationSetting.enabled,
        showPreviews: AppleShowPreviewSetting.always,
        sound: AppleNotificationSetting.enabled,
        timeSensitive: AppleNotificationSetting.notSupported,
        criticalAlert: AppleNotificationSetting.notSupported,
        providesAppNotificationSettings: AppleNotificationSetting.notSupported,
      );

  @override
  Future<String?> getAPNSToken() async => 'apns-token';

  @override
  Future<String?> getToken({
    String? vapidKey,
    String? serviceWorkerScriptPath,
  }) async => 'new-account-token';

  @override
  Future<void> deleteToken() async => events.add('delete-old-token');
}

class _Repository extends NotificationsRepository {
  _Repository(this.events) : super(Dio());

  final List<String> events;
  final revokeRelease = Completer<void>();
  final registered = Completer<void>();

  @override
  Future<void> revokeDevice(String deviceId) async {
    events.add('revoke-old-device');
    await revokeRelease.future;
  }

  @override
  Future<String> registerDevice({
    required String fcmToken,
    required String platform,
  }) async {
    events.add('register-new-token');
    registered.complete();
    return 'new-device';
  }
}

class _FlakyRevokeRepository extends NotificationsRepository {
  _FlakyRevokeRepository() : super(Dio());

  final registered = Completer<void>();
  int revokeAttempts = 0;

  @override
  Future<String> registerDevice({
    required String fcmToken,
    required String platform,
  }) async {
    registered.complete();
    return 'device-to-revoke';
  }

  @override
  Future<void> revokeDevice(String deviceId) async {
    revokeAttempts++;
    if (revokeAttempts == 1) throw StateError('offline');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'account switch cleans up the old token before registering the new one',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      SharedPreferences.setMockInitialValues({
        'safra.push.device.old-user': 'old-device',
        'safra.push.new-user': true,
      });
      final preferences = await SharedPreferences.getInstance();
      final backend = SessionBackend((_) => (200, {}));
      final gate = SessionGate(
        backend.client,
        AuthRepository(backend.client),
        checkOnStart: false,
      )..setStateForTest(SessionState.traveler, 'old-user');
      final events = <String>[];
      final repository = _Repository(events);
      final controller = PushController(
        gate,
        repository,
        preferences,
        (_, {includeNotifications = true}) {},
        messaging: _Messaging(events),
      );
      addTearDown(() async {
        controller.dispose();
        await gate.close();
        backend.client.close();
        debugDefaultTargetPlatformOverride = null;
      });

      await Future<void>.delayed(Duration.zero);
      gate.setStateForTest(SessionState.guest);
      gate.setStateForTest(SessionState.traveler, 'new-user');
      await Future<void>.delayed(Duration.zero);
      expect(events, ['revoke-old-device']);

      repository.revokeRelease.complete();
      await repository.registered.future.timeout(const Duration(seconds: 2));
      expect(events, [
        'revoke-old-device',
        'delete-old-token',
        'register-new-token',
      ]);
    },
  );

  test('failed opt-out revocation is retried after reconnect', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    SharedPreferences.setMockInitialValues({'safra.push.user': true});
    final preferences = await SharedPreferences.getInstance();
    final backend = SessionBackend((_) => (200, {}));
    final gate = SessionGate(
      backend.client,
      AuthRepository(backend.client),
      checkOnStart: false,
    )..setStateForTest(SessionState.traveler, 'user');
    final repository = _FlakyRevokeRepository();
    final events = <String>[];
    final controller = PushController(
      gate,
      repository,
      preferences,
      (_, {includeNotifications = true}) {},
      messaging: _Messaging(events),
    );
    addTearDown(() async {
      controller.dispose();
      await gate.close();
      backend.client.close();
      debugDefaultTargetPlatformOverride = null;
    });

    await repository.registered.future.timeout(const Duration(seconds: 2));
    await Future<void>.delayed(Duration.zero);
    expect(await controller.setEnabled(false), PushToggleResult.disabled);
    expect(repository.revokeAttempts, 1);
    expect(
      preferences.getString('safra.push.pending_revoke.user'),
      'device-to-revoke',
    );
    expect(events, contains('delete-old-token'));

    await controller.synchronizeAfterReconnect();
    expect(repository.revokeAttempts, 2);
    expect(preferences.getString('safra.push.pending_revoke.user'), isNull);
  });
}
