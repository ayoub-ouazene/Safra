import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session_gate.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_client_provider.dart';
import '../../providers/trip_providers.dart';
import '../../providers/notification_providers.dart';
import 'agency_models.dart';
import 'agency_repository.dart';
import '../../providers/offline_cache_providers.dart';

export '../../core/network/api_client_provider.dart';

final _agencyOwnerProvider = Provider<String?>((ref) {
  final gate = ref.watch(sessionGateProvider);
  gate.addListener(ref.invalidateSelf);
  ref.onDispose(() => gate.removeListener(ref.invalidateSelf));
  return gate.state == SessionState.agency ? gate.userId : null;
});

final agencyRepositoryProvider = Provider<AgencyRepository>((ref) {
  final owner = ref.watch(_agencyOwnerProvider);
  if (owner == null) {
    throw const ApiException('An Agency session is required.', 403);
  }
  return AgencyRepository(
    ref.watch(apiClientProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});

final agencyProfileProvider = FutureProvider<AgencyProfile>(
  (ref) {
    ref.watch(cacheCollectionRevisionProvider('agency_profile'));
    return ref.watch(agencyRepositoryProvider).fetchProfile();
  },
);

final agencyTripsProvider = FutureProvider<List<AgencyTrip>>(
  (ref) {
    ref.watch(cacheCollectionRevisionProvider('agency_trips'));
    return ref.watch(agencyRepositoryProvider).fetchTrips();
  },
);

final agencyRecentReservationsProvider =
    FutureProvider<List<AgencyReservation>>((ref) async {
      ref.watch(cacheCollectionRevisionProvider('agency_reservations'));
      final repository = ref.watch(agencyRepositoryProvider);
      final trips = await ref.watch(agencyTripsProvider.future);
      final batches = await Future.wait(
        trips.take(10).map(repository.fetchReservationsForTrip),
      );
      final reservations = batches.expand((batch) => batch).toList()
        ..sort((left, right) => right.submittedAt.compareTo(left.submittedAt));
      return reservations.take(5).toList(growable: false);
    });

final agencyCoverProvider = FutureProvider.autoDispose
    .family<AgencyTripCover?, String>(
      (ref, tripId) {
        ref.watch(cacheCollectionRevisionProvider('agency_cover'));
        return ref.watch(agencyRepositoryProvider).fetchCover(tripId);
      },
    );

final agencyTripProvider = FutureProvider.family<AgencyTrip, String>((
  ref,
  tripId,
) async {
  final trips = await ref.watch(agencyTripsProvider.future);
  return trips.firstWhere((trip) => trip.id == tripId);
});

final agencyReservationsProvider =
    FutureProvider.family<List<AgencyReservation>, AgencyReservationQuery>(
      (ref, query) {
        ref.watch(cacheCollectionRevisionProvider('agency_reservations'));
        return ref
            .watch(agencyRepositoryProvider)
            .fetchReservations(query.tripId, status: query.status);
      },
    );

final agencyReservationProvider =
    FutureProvider.family<AgencyReservation, String>(
      (ref, reservationId) {
        ref.watch(cacheCollectionRevisionProvider('agency_reservation_detail'));
        return ref.watch(agencyRepositoryProvider).fetchReservation(reservationId);
      },
    );

final agencyParticipantsProvider =
    FutureProvider.family<List<AgencyRosterParticipant>, String>(
      (ref, tripId) =>
          ref.watch(agencyRepositoryProvider).fetchParticipants(tripId),
    );

final agencyWaitingListProvider =
    FutureProvider.family<List<AgencyReservation>, String>(
      (ref, tripId) {
        ref.watch(cacheCollectionRevisionProvider('agency_waiting_list'));
        return ref.watch(agencyRepositoryProvider).fetchWaitingList(tripId);
      },
    );

final agencyFormProvider = FutureProvider.autoDispose
    .family<AgencyForm, String>(
      (ref, tripId) {
        ref.watch(cacheCollectionRevisionProvider('agency_form'));
        return ref.watch(agencyRepositoryProvider).fetchForm(tripId);
      },
    );

final agencyAnnouncementsProvider =
    FutureProvider.family<List<AgencyAnnouncement>, String>(
      (ref, tripId) {
        ref.watch(cacheCollectionRevisionProvider('agency_announcements'));
        return ref.watch(agencyRepositoryProvider).fetchAnnouncements(tripId);
      },
    );

final agencyActionProvider =
    StateNotifierProvider<AgencyActionController, AsyncValue<void>>(
      (ref) => AgencyActionController(ref),
    );

class AgencyActionController extends StateNotifier<AsyncValue<void>> {
  AgencyActionController(this._ref) : super(const AsyncData<void>(null)) {
    _ref.onDispose(() => _disposed = true);
  }

  final Ref _ref;
  bool _disposed = false;

  Future<void> updateProfile(Map<String, dynamic> changes) async {
    await run((repository) => repository.updateProfile(changes));
    if (_disposed) return;
    _ref.invalidate(agencyProfileProvider);
  }

  Future<T> run<T>(
    Future<T> Function(AgencyRepository repository) action,
  ) async {
    if (!_disposed) state = const AsyncLoading<void>();
    try {
      final result = await action(_ref.read(agencyRepositoryProvider));
      if (!_disposed) state = const AsyncData<void>(null);
      return result;
    } catch (error, stackTrace) {
      if (!_disposed) state = AsyncError<void>(error, stackTrace);
      rethrow;
    }
  }
}

final agencyReservationMutationProvider =
    StateNotifierProvider<
      AgencyReservationMutationController,
      Map<String, bool>
    >((ref) => AgencyReservationMutationController(ref));

class AgencyReservationMutationController
    extends StateNotifier<Map<String, bool>> {
  AgencyReservationMutationController(this._ref) : super(const {}) {
    _ref.onDispose(() => _disposed = true);
  }

  final Ref _ref;
  bool _disposed = false;

  Future<void> decide(
    String tripId,
    String reservationId,
    String decision, {
    String? reason,
  }) async {
    if (_disposed || state[reservationId] == true) return;
    state = {...state, reservationId: true};
    try {
      await _ref
          .read(agencyRepositoryProvider)
          .decideReservation(reservationId, decision, reason: reason);
      if (_disposed) return;
      _ref.invalidate(agencyReservationProvider(reservationId));
      _ref.invalidate(agencyTripsProvider);
      _ref.invalidate(agencyRecentReservationsProvider);
      _ref.invalidate(agencyReservationsProvider);
      _ref.invalidate(tripDetailsProvider(tripId));
      _ref.invalidate(exploreTripsProvider);
      _ref.invalidate(agencyParticipantsProvider(tripId));
      _ref.invalidate(agencyWaitingListProvider(tripId));
      _ref.invalidate(notificationsProvider);
    } finally {
      if (!_disposed) {
        final next = {...state}..remove(reservationId);
        state = next;
      }
    }
  }
}
