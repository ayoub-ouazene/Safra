import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mobile/app/session_gate.dart';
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

  test('push refreshes only the recipient role and related collections', () {
    const reservation = {
      'notification_id': 'n',
      'reservation_id': 'r',
      'trip_id': 't',
    };
    expect(
      pushAffectedCollections(SessionState.traveler, reservation),
      {
        'notifications',
        'traveler_reservations',
        'traveler_reservation_detail',
        'public_trips',
        'public_trip_detail',
      },
    );
    expect(
      pushAffectedCollections(SessionState.agency, reservation),
      {
        'notifications',
        'agency_reservations',
        'agency_reservation_detail',
        'agency_waiting_list',
        'agency_trips',
        'public_trips',
        'public_trip_detail',
      },
    );
    expect(
      pushAffectedCollections(SessionState.traveler, const {
        'notification_id': 'n',
        'announcement_id': 'a',
        'trip_id': 't',
      }),
      {'notifications', 'traveler_announcements'},
    );
    expect(
      pushAffectedCollections(
        SessionState.agency,
        reservation,
        includeNotifications: false,
      ),
      isNot(contains('notifications')),
    );
  });
}
