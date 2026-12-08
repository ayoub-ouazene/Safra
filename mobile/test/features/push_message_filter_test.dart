import 'package:flutter_test/flutter_test.dart';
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
}
