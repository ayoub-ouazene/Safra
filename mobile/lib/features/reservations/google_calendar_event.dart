import '../../data/models/reservation_models.dart';
import '../../l10n/app_localizations.dart';
import '../trip_details/trip_sharing.dart';

final _dateSeparators = RegExp(r'[-:]');

String _calendarTime(DateTime utc) =>
    '${utc.toIso8601String().substring(0, 19).replaceAll(_dateSeparators, '')}Z';

/// A Google Calendar review page containing only public trip information.
Uri? googleCalendarEventUrl(
  ReservationTripSummary trip,
  AppLocalizations l10n,
) {
  final start = trip.startsAt.toUtc();
  final end = trip.endsAt.toUtc();
  if (start.year < 1 ||
      end.year > 9999 ||
      !end.isAfter(start) ||
      trip.id.trim().isEmpty ||
      trip.title.trim().isEmpty) {
    return null;
  }

  final startText = _calendarTime(start);
  final endText = _calendarTime(end);
  if (startText == endText) return null;

  final location = [
    trip.departureCity,
    trip.departureLocation,
  ].nonNulls.map((value) => value.trim()).where((value) => value.isNotEmpty);
  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': trip.title,
    'dates': '$startText/$endText',
    'ctz': 'Africa/Algiers',
    'details': l10n.calendarTripDetails(tripShareUrl(trip.id).toString()),
    if (location.isNotEmpty) 'location': location.join(' · '),
  });
}
