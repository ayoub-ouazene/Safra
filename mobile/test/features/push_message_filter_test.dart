import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mobile/features/notifications/push_controller.dart';

void main() {
  test('Firebase Console test is accepted for the signed-in device', () {
    expect(pushTargetsUser('traveler-1', const {}), isTrue);
    expect(
      pushTargetsUser('traveler-1', const {'recipient_user_id': 'traveler-1'}),
      isTrue,
    );
    expect(
      pushTargetsUser('traveler-1', const {'recipient_user_id': 'traveler-2'}),
      isFalse,
    );
    expect(pushTargetsUser(null, const {}), isFalse);
  });

  test('disabled Safra channel is reported even when app permission is on', () {
    expect(pushChannelBlocked(null), isFalse);
    expect(
      pushChannelBlocked(const [
        AndroidNotificationChannel(
          'other',
          'Other',
          importance: Importance.none,
        ),
        AndroidNotificationChannel(
          'safra_notifications',
          'Safra',
          importance: Importance.high,
        ),
      ]),
      isFalse,
    );
    expect(
      pushChannelBlocked(const [
        AndroidNotificationChannel(
          'safra_notifications',
          'Safra',
          importance: Importance.none,
        ),
      ]),
      isTrue,
    );
  });
}
