import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session_gate.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_client_provider.dart';
import 'agency_models.dart';
import 'agency_repository.dart';

export '../../core/network/api_client_provider.dart';

final agencyRepositoryProvider = Provider<AgencyRepository>((ref) {
  // Account changes invalidate all cached Agency lists, profiles and details.
  final owner = ref.watch(
    sessionGateProvider.select(
      (gate) => gate.state == SessionState.agency ? gate.userId : null,
    ),
  );
  if (owner == null) {
    throw const ApiException('An Agency session is required.', 403);
  }
  return AgencyRepository(ref.watch(apiClientProvider));
});

final agencyProfileProvider = FutureProvider<AgencyProfile>(
  (ref) => ref.watch(agencyRepositoryProvider).fetchProfile(),
);

final agencyTripsProvider = FutureProvider<List<AgencyTrip>>(
  (ref) => ref.watch(agencyRepositoryProvider).fetchTrips(),
);

final agencyRecentReservationsProvider =
    FutureProvider<List<AgencyReservation>>((ref) async {
      final repository = ref.watch(agencyRepositoryProvider);
      final trips = await ref.watch(agencyTripsProvider.future);
      final batches = await Future.wait(
        trips.take(10).map(repository.fetchReservationsForTrip),
      );
      final reservations = batches.expand((batch) => batch).toList()
        ..sort((left, right) => right.submittedAt.compareTo(left.submittedAt));
      return reservations.take(5).toList(growable: false);
    });

final agencyTripProvider = FutureProvider.family<AgencyTrip, String>((
  ref,
  tripId,
) async {
  final trips = await ref.watch(agencyTripsProvider.future);
  return trips.firstWhere((trip) => trip.id == tripId);
});

final agencyReservationsProvider =
    FutureProvider.family<List<AgencyReservation>, AgencyReservationQuery>(
      (ref, query) => ref
          .watch(agencyRepositoryProvider)
          .fetchReservations(query.tripId, status: query.status),
    );

final agencyReservationProvider =
    FutureProvider.family<AgencyReservation, String>(
      (ref, reservationId) =>
          ref.watch(agencyRepositoryProvider).fetchReservation(reservationId),
    );

final agencyParticipantsProvider =
    FutureProvider.family<List<AgencyRosterParticipant>, String>(
      (ref, tripId) =>
          ref.watch(agencyRepositoryProvider).fetchParticipants(tripId),
    );

final agencyWaitingListProvider =
    FutureProvider.family<List<AgencyReservation>, String>(
      (ref, tripId) =>
          ref.watch(agencyRepositoryProvider).fetchWaitingList(tripId),
    );

final agencyFormProvider = FutureProvider.family<AgencyForm, String>(
  (ref, tripId) => ref.watch(agencyRepositoryProvider).fetchForm(tripId),
);

final agencyAnnouncementsProvider =
    FutureProvider.family<List<AgencyAnnouncement>, String>(
      (ref, tripId) =>
          ref.watch(agencyRepositoryProvider).fetchAnnouncements(tripId),
    );

final agencyNotificationsProvider = FutureProvider<List<AgencyNotification>>(
  (ref) => ref.watch(agencyRepositoryProvider).fetchNotifications(),
);

final agencyActionProvider =
    StateNotifierProvider<AgencyActionController, AsyncValue<void>>(
      (ref) => AgencyActionController(ref),
    );

class AgencyActionController extends StateNotifier<AsyncValue<void>> {
  AgencyActionController(this._ref) : super(const AsyncData<void>(null));

  final Ref _ref;

  Future<T> run<T>(
    Future<T> Function(AgencyRepository repository) action,
  ) async {
    state = const AsyncLoading<void>();
    try {
      final result = await action(_ref.read(agencyRepositoryProvider));
      state = const AsyncData<void>(null);
      return result;
    } catch (error, stackTrace) {
      state = AsyncError<void>(error, stackTrace);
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
  AgencyReservationMutationController(this._ref) : super(const {});

  final Ref _ref;

  Future<void> decide(
    String tripId,
    String reservationId,
    String decision, {
    String? reason,
  }) async {
    if (state[reservationId] == true) return;
    state = {...state, reservationId: true};
    try {
      await _ref
          .read(agencyRepositoryProvider)
          .decideReservation(reservationId, decision, reason: reason);
      _ref.invalidate(agencyReservationProvider(reservationId));
      _ref.invalidate(agencyTripsProvider);
      _ref.invalidate(agencyRecentReservationsProvider);
      _ref.invalidate(agencyReservationsProvider);
    } finally {
      final next = {...state}..remove(reservationId);
      state = next;
    }
  }
}
