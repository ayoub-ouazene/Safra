import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/features/reservations/google_calendar_event.dart';
import 'package:mobile/features/trip_details/trip_sharing.dart';
import 'package:mobile/l10n/app_localizations.dart';

ReservationTripSummary eventTrip({
  String? city = 'Alger',
  String? meetingPoint = 'Gare d’Alger & entrée n° 2',
  DateTime? startsAt,
  DateTime? endsAt,
}) => ReservationTripSummary(
  id: 'fcf2b4de-4675-4dea-aaf8-506029c8bd13',
  title: 'Djanet & le Tassili — رحلة',
  destinationCity: 'Djanet',
  departureCity: city,
  departureLocation: meetingPoint,
  startsAt: startsAt ?? DateTime.parse('2027-02-04T08:30:00+01:00'),
  endsAt: endsAt ?? DateTime.parse('2027-02-06T17:00:00Z'),
  description: 'Unrelated description kept outside the event',
);

void main() {
  for (final locale in ['en', 'fr', 'ar']) {
    test(
      'encodes the public trip event and preserves both instants in $locale',
      () {
        final l10n = lookupAppLocalizations(Locale(locale));
        final trip = eventTrip();
        final url = googleCalendarEventUrl(trip, l10n)!;
        expect(url.scheme, 'https');
        expect(url.host, 'calendar.google.com');
        expect(url.path, '/calendar/render');
        expect(url.queryParameters, {
          'action': 'TEMPLATE',
          'text': 'Djanet & le Tassili — رحلة',
          'dates': '20270204T073000Z/20270206T170000Z',
          'ctz': 'Africa/Algiers',
          'location': 'Alger · Gare d’Alger & entrée n° 2',
          'details': l10n.calendarTripDetails(tripShareUrl(trip.id).toString()),
        });
        expect(url.toString(), contains('%26'));
        expect(url.toString(), contains('%D8%B1'));
        expect(url.toString(), isNot(contains(trip.description!)));
        expect(
          url.queryParameters['details'],
          contains('https://safra-travel-dz.vercel.app/trips/${trip.id}'),
        );
      },
    );
  }

  test(
    'uses only known location data and omits an entirely missing location',
    () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        googleCalendarEventUrl(
          eventTrip(meetingPoint: '   '),
          l10n,
        )!.queryParameters['location'],
        'Alger',
      );
      expect(
        googleCalendarEventUrl(
          eventTrip(city: null, meetingPoint: 'Camp'),
          l10n,
        )!.queryParameters['location'],
        'Camp',
      );
      expect(
        googleCalendarEventUrl(
          eventTrip(city: null, meetingPoint: null),
          l10n,
        )!.queryParameters.containsKey('location'),
        isFalse,
      );
    },
  );

  test('rejects reversed, identical and out-of-range timestamps', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    for (final end in [
      DateTime.utc(2027, 2, 3),
      DateTime.utc(2027, 2, 4, 7, 30),
      DateTime.utc(10000),
    ]) {
      expect(googleCalendarEventUrl(eventTrip(endsAt: end), l10n), isNull);
    }
  });
}
