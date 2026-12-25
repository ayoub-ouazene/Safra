import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/reminders/reminder_notifications.dart';

void main() {
  const trip = '12345678-abcd-1234-abcd-123456789abc';
  const booking = '87654321-abcd-1234-abcd-123456789abc';
  test('opens the correct agency and traveler reminder destinations', () {
    expect(
      reminderNotificationPath('agency', {
        'type': 'contextual_reminder',
        'campaign_id': 'agency_pro_expiry',
      }),
      '/agency/billing',
    );
    expect(
      reminderNotificationPath('traveler', {
        'type': 'contextual_reminder',
        'campaign_id': 'agency_pro_expiry',
      }),
      isNull,
    );
    expect(
      reminderNotificationPath('agency', {
        'type': 'contextual_reminder',
        'campaign_id': 'agency_checkin',
        'trip_id': trip,
      }),
      '/agency/trips/$trip/check-in',
    );
    expect(
      reminderNotificationPath('agency', {
        'type': 'contextual_reminder',
        'campaign_id': 'agency_memories',
        'trip_id': trip,
      }),
      '/agency/trips/$trip/memories',
    );
    expect(
      reminderNotificationPath('traveler', {
        'type': 'contextual_reminder',
        'campaign_id': 'traveler_ticket',
        'reservation_id': booking,
      }),
      '/traveler/reservations/$booking/ticket',
    );
  });
  test('rejects cross-role, malformed and arbitrary destinations', () {
    expect(
      reminderNotificationPath('traveler', {
        'type': 'contextual_reminder',
        'campaign_id': 'agency_checkin',
        'trip_id': trip,
      }),
      isNull,
    );
    expect(
      reminderNotificationPath('agency', {
        'type': 'contextual_reminder',
        'campaign_id': 'agency_memories',
        'trip_id': '../../billing',
      }),
      isNull,
    );
    expect(
      reminderNotificationPath('traveler', {
        'type': 'contextual_reminder',
        'campaign_id': 'custom',
        'action_path': 'https://example.com',
      }),
      isNull,
    );
    expect(
      reminderNotificationPath('guest', {
        'type': 'contextual_reminder',
        'campaign_id': 'traveler_ticket',
        'reservation_id': booking,
      }),
      isNull,
    );
    expect(
      reminderNotificationPath('agency', {
        'type': 'trip_updated',
        'campaign_id': 'agency_checkin',
        'trip_id': trip,
      }),
      isNull,
    );
  });
  test('inbox copy follows the selected language with a safe fallback', () {
    const data = {
      'localized_copy': {
        'en': {'title': 'Ticket ready', 'body': 'Trip\nOpen your ticket'},
        'fr': {'title': 'Billet prêt', 'body': 'Voyage\nOuvrez votre billet'},
        'ar': {'title': 'تذكرتك جاهزة', 'body': 'رحلة\nافتح تذكرتك'},
      },
    };
    expect(reminderNotificationText(data, 'fr', 'title'), 'Billet prêt');
    expect(reminderNotificationText(data, 'ar', 'title'), 'تذكرتك جاهزة');
    expect(
      reminderNotificationText(data, 'fr', 'body'),
      'Voyage\nOuvrez votre billet',
    );
    expect(reminderNotificationText(data, 'de', 'title'), 'Ticket ready');
    expect(reminderNotificationText({}, 'fr', 'title'), isNull);
    expect(
      reminderNotificationText({'localized_copy': 'bad'}, 'ar', 'body'),
      isNull,
    );
  });
}
