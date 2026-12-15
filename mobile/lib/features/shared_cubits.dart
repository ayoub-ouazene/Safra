import '../core/state/load_cubit.dart';
import '../core/storage/cache_changes.dart';
import '../data/models/notification_models.dart';
import '../data/models/profile_models.dart';
import '../data/models/reservation_models.dart';
import '../data/repositories/notifications_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/reservations_repository.dart';
import 'agency/agency_catalogs.dart';
import 'agency/agency_models.dart';

class ReservationsCubit extends LoadCubit<List<ReservationListItem>> {
  ReservationsCubit(
    this._repository,
    Future<List<ReservationListItem>> Function() fetch,
    CacheChanges changes,
  ) : super(fetch, changes, 'traveler_reservations');
  final ReservationsRepository _repository;

  Future<ReservationDetails> submit({
    required String tripId,
    required String formVersionId,
    required List<Map<String, dynamic>> participants,
    required List<Map<String, dynamic>> bookingAnswers,
    required List<Map<String, dynamic>> participantAnswers,
    required String idempotencyKey,
  }) => write(
    () => _repository.submit(
      tripId: tripId,
      formVersionId: formVersionId,
      participants: participants,
      bookingAnswers: bookingAnswers,
      participantAnswers: participantAnswers,
      idempotencyKey: idempotencyKey,
    ),
  );

  Future<ReservationDetails> edit({
    required String reservationId,
    required String formVersionId,
    required List<Map<String, dynamic>> participants,
    required List<Map<String, dynamic>> bookingAnswers,
    required List<Map<String, dynamic>> participantAnswers,
  }) => write(
    () => _repository.edit(
      reservationId: reservationId,
      formVersionId: formVersionId,
      participants: participants,
      bookingAnswers: bookingAnswers,
      participantAnswers: participantAnswers,
    ),
    also: const {'traveler_reservation_detail'},
  );

  Future<ReservationDetails> withdraw(String id) => write(
    () => _repository.withdraw(id),
    also: const {'traveler_reservation_detail'},
  );
}

class NotificationsCubit extends LoadCubit<List<AppNotification>> {
  NotificationsCubit(
    this._repository,
    Future<List<AppNotification>> Function() fetch,
    CacheChanges changes,
  ) : super(fetch, changes, 'notifications');
  final NotificationsRepository _repository;
  Future<int> markAllRead() => write(_repository.markAllRead);
  Future<AppNotification> markRead(String id) =>
      write(() => _repository.markRead(id));
}

class IdentityCubit extends LoadCubit<Identity> {
  IdentityCubit(Future<Identity> Function() fetch, CacheChanges changes)
    : super(fetch, changes, 'identity');
}

class TravelerProfileCubit extends LoadCubit<TravelerProfile> {
  TravelerProfileCubit(
    this._repository,
    Future<TravelerProfile> Function() fetch,
    CacheChanges changes,
  ) : super(fetch, changes, 'traveler_profile');
  final ProfileRepository _repository;
  Future<TravelerProfile> save({
    required String fullName,
    String? homeCity,
    String? phone,
    String? dateOfBirth,
    String? homeWilayaCode,
  }) => write(
    () => _repository.updateTravelerProfile(
      fullName: fullName,
      homeCity: homeCity,
      phone: phone,
      dateOfBirth: dateOfBirth,
      homeWilayaCode: homeWilayaCode,
    ),
  );
}

class WilayasCubit extends LoadCubit<List<AgencyCatalogOption>> {
  WilayasCubit(
    Future<List<AgencyCatalogOption>> Function() fetch,
    CacheChanges changes,
  ) : super(fetch, changes, 'wilayas', accountScoped: false);
}

class AgencyProfileCubit extends LoadCubit<AgencyProfile> {
  AgencyProfileCubit(
    Future<AgencyProfile> Function() fetch,
    CacheChanges changes,
  ) : super(fetch, changes, 'agency_profile');
}

class AgencyTripsCubit extends LoadCubit<List<AgencyTrip>> {
  AgencyTripsCubit(
    Future<List<AgencyTrip>> Function() fetch,
    CacheChanges changes,
  ) : super(fetch, changes, 'agency_trips');
}

class RecentReservationsCubit extends LoadCubit<List<AgencyReservation>> {
  RecentReservationsCubit(
    Future<List<AgencyReservation>> Function() fetch,
    CacheChanges changes,
  ) : super(
        fetch,
        changes,
        'agency_reservations',
        related: const {'agency_trips'},
      );
}
