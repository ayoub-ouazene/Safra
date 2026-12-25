import 'models/announcement_models.dart';
import 'models/notification_models.dart';
import 'models/reservation_models.dart';
import 'models/trip_models.dart';
import 'models/trip_history_models.dart';
import '../features/agency/agency_models.dart';

/// Use the same DTO checks for an offline read and its synchronization label.
void validateCacheSnapshot(String collection, Object? value) {
  switch (collection) {
    case 'traveler_trip_history':
      TripHistoryPage.fromJson(value as Map<String, dynamic>);
      return;
    case 'traveler_reservations':
      for (final item in value as List) {
        ReservationListItem.fromJson(item as Map<String, dynamic>);
      }
      return;
    case 'notifications':
      for (final item in value as List) {
        AppNotification.fromJson(item as Map<String, dynamic>);
      }
      return;
    case 'traveler_announcements':
      for (final item in value as List) {
        TripAnnouncement.fromJson(item as Map<String, dynamic>);
      }
      return;
    case 'agency_trips':
      for (final item in value as List) {
        AgencyTrip.fromJson(item as Map<String, dynamic>);
      }
      return;
    case 'traveler_reservation_detail':
      ReservationDetails.fromJson(value as Map<String, dynamic>);
      return;
    case 'public_trip_detail':
      final payload = value as Map<String, dynamic>;
      final trip = Map<String, dynamic>.from(payload['trip'] as Map);
      trip['agency'] = payload['agency'];
      trip['confirmed_seats'] = payload['confirmed_seats'];
      trip['available_seats'] = payload['available_seats'];
      trip['media'] = payload['media'];
      Trip.fromJson(trip);
      return;
    default:
      throw UnsupportedError('No synchronization validator for $collection');
  }
}
