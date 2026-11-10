import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/shared/data/development_mock_environment.dart';
import 'package:mobile/features/shared/domain/repositories.dart';
import 'package:mobile/features/shared/domain/safra_models.dart';

void main() {
  late DevelopmentMockStore store;
  late FakeTripRepository trips;
  late FakeReservationRepository reservations;
  late FakeNotificationRepository notifications;

  setUp(() {
    store = DevelopmentMockStore();
    trips = FakeTripRepository(store: store);
    reservations = FakeReservationRepository(store: store);
    notifications = FakeNotificationRepository(store: store);
  });

  test('seeds the complete traveler dataset', () async {
    final results = await trips.searchTrips(availableOnly: false);
    expect(results.length, 12);
    expect(store.trips.length, 12);
    expect(store.forms.length, 12);
    expect((await reservations.getMyReservations()).length, 4);
    expect(store.notifications.length, 2);
  });

  test('submits multiple participants and preserves answers', () async {
    final result = await reservations.submitReservation(
      tripId: 'trip-1',
      formVersionId: 'form-trip-1',
      participants: const [
        Participant(id: 'p1', fullName: 'Amina Benali', isPrimary: true),
        Participant(id: 'p2', fullName: 'Yasmine Benali', isPrimary: false),
      ],
      answers: const [
        Answer(id: 'a1', fieldId: 'field-diet', value: 'Sans viande'),
      ],
      idempotencyKey: 'reservation-new-1',
    );
    expect(result.participants, hasLength(2));
    expect(result.answers.single.value, 'Sans viande');
    expect(result.status, ReservationStatus.pendingReview);
  });

  test(
    'agency review enforces capacity and assigns waitlist position',
    () async {
      final waitlisted = (await reservations.getMyReservations()).firstWhere(
        (r) => r.status == ReservationStatus.waitlisted,
      );
      final reviewed = await reservations.reviewReservation(
        waitlisted.id,
        ReservationStatus.waitlisted,
      );
      expect(reviewed.waitlistPosition, isNotNull);
      expect(
        (await reservations.getWaitlist(waitlisted.trip.id)).first.id,
        reviewed.id,
      );

      final fullTrip = store.trips.firstWhere((trip) => trip.id == 'trip-2');
      final fullReservation = (await reservations.getMyReservations())
          .firstWhere((r) => r.trip.id == fullTrip.id);
      expect(
        () => reservations.reviewReservation(
          fullReservation.id,
          ReservationStatus.confirmed,
        ),
        throwsStateError,
      );
    },
  );

  test('withdrawal and notification read state persist in the store', () async {
    final reservation = (await reservations.getMyReservations()).first;
    await reservations.withdrawReservation(
      reservation.id,
      reason: 'Changement de programme',
    );
    expect(
      (await reservations.getReservation(reservation.id)).status,
      ReservationStatus.cancelledByTraveler,
    );

    await notifications.markRead('notification-2');
    expect(
      (await notifications.getInbox())
          .firstWhere((n) => n.id == 'notification-2')
          .isRead,
      true,
    );
  });

  test('search supports filtering and sorting', () async {
    final cheap = await trips.searchTrips(
      maxPriceDzd: 10000,
      availableOnly: false,
      sort: TripSort.priceLowToHigh,
    );
    expect(cheap, isNotEmpty);
    expect(
      cheap.first.pricePerPersonDzd,
      lessThanOrEqualTo(cheap.last.pricePerPersonDzd),
    );
    expect(await trips.searchTrips(destinationWilayaCode: '31'), isNotEmpty);
  });

  test('development reset restores original state', () async {
    await notifications.markAllRead();
    store.profile = const TravelerProfile(
      userId: 'traveler-1',
      fullName: 'Changed',
    );
    await store.persist();
    store.resetSync();
    await store.persist();
    expect(store.profile.fullName, 'Amina Benali');
    expect((await notifications.getInbox()).where((n) => n.isRead), isEmpty);
  });
}
