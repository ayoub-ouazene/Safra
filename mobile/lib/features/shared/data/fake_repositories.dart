import '../../auth/domain/auth_session.dart';
import '../domain/repositories.dart';
import '../domain/safra_models.dart';

final class FakeSafraData {
  static const agency = AgencySummary(
    id: 'agency-1',
    name: 'Nomad Algeria',
    verificationStatus: VerificationStatus.verified,
    description: 'Small-group Algerian adventures.',
  );
  static final trip = TripDetail(
    id: 'trip-1',
    title: 'Timimoun Red Oasis Trek',
    categoryCode: 'sahara',
    departure: const TripLocation(
      wilayaCode: '16',
      city: 'Algiers',
      location: 'Ruisseau Station, Gate 2',
    ),
    destination: const TripLocation(
      wilayaCode: '01',
      city: 'Adrar',
      location: 'Timimoun',
    ),
    startsAt: DateTime.utc(2026, 11, 14, 5),
    endsAt: DateTime.utc(2026, 11, 16, 17),
    durationDays: 3,
    pricePerPersonDzd: 18500,
    capacity: 24,
    confirmedSeats: 18,
    availableSeats: 6,
    agency: agency,
    description:
        'A guided desert weekend through red dunes and oasis villages.',
    media: const [
      TripMedia(
        id: 'media-1',
        url: 'assets/images/trips/trip1.jpg',
        isCover: true,
        altText: 'Timimoun dunes',
      ),
    ],
    includedServices: ['Transport', 'Breakfast', 'Local guide'],
    excludedServices: ['Personal expenses'],
    allowCompanions: true,
    maxParticipantsPerReservation: 4,
  );
  static final form = DynamicFormVersion(
    id: 'form-1',
    tripId: 'trip-1',
    versionNumber: 1,
    title: 'Traveler details',
    status: FormVersionStatus.published,
    isCurrent: true,
    instructions: 'Tell the agency who is traveling.',
    fields: const [
      DynamicFormField(
        id: 'field-1',
        fieldKey: 'diet',
        label: 'Dietary requirements',
        fieldType: FormFieldType.text,
        answerScope: AnswerScope.participant,
        isRequired: false,
        sortOrder: 0,
      ),
    ],
  );
}

final class FakeAuthRepository implements AuthRepository {
  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
  }) async =>
      const AuthResult(userId: 'traveler-1', accountType: AccountType.traveler);
  @override
  Future<void> signOut() async {}
  @override
  Future<AuthResult> registerTraveler({
    required String fullName,
    required String identifier,
    required String password,
  }) async =>
      const AuthResult(userId: 'traveler-1', accountType: AccountType.traveler);
  @override
  Future<void> requestPasswordReset(String identifier) async {}
}

final class FakeTripRepository implements TripRepository {
  @override
  Future<List<TripSummary>> searchTrips({
    String? departureWilayaCode,
    String? destinationWilayaCode,
    String? categoryCode,
    DateTime? startsAfter,
    int? minDurationDays,
    int? maxDurationDays,
    double? minPriceDzd,
    double? maxPriceDzd,
    bool availableOnly = true,
    TripSort sort = TripSort.earliest,
  }) async {
    final t = FakeSafraData.trip;
    if (departureWilayaCode != null &&
        departureWilayaCode != t.departure.wilayaCode) {
      return [];
    }
    if (destinationWilayaCode != null &&
        destinationWilayaCode != t.destination.wilayaCode) {
      return [];
    }
    if (categoryCode != null && categoryCode != t.categoryCode) return [];
    if (startsAfter != null && !t.startsAt.isAfter(startsAfter)) return [];
    if (minDurationDays != null && t.durationDays < minDurationDays) return [];
    if (maxDurationDays != null && t.durationDays > maxDurationDays) return [];
    if (minPriceDzd != null && t.pricePerPersonDzd < minPriceDzd) return [];
    if (maxPriceDzd != null && t.pricePerPersonDzd > maxPriceDzd) return [];
    if (availableOnly && t.availableSeats == 0) return [];
    final results = [t];
    results.sort(
      (a, b) => switch (sort) {
        TripSort.earliest => a.startsAt.compareTo(b.startsAt),
        TripSort.priceLowToHigh => a.pricePerPersonDzd.compareTo(
          b.pricePerPersonDzd,
        ),
        TripSort.priceHighToLow => b.pricePerPersonDzd.compareTo(
          a.pricePerPersonDzd,
        ),
        TripSort.availability => b.availableSeats.compareTo(a.availableSeats),
      },
    );
    return results;
  }

  @override
  Future<TripDetail> getTrip(String tripId) async => FakeSafraData.trip;
  @override
  Future<DynamicFormVersion> getRegistrationForm(String tripId) async =>
      FakeSafraData.form;
}

final class FakeReservationRepository implements ReservationRepository {
  final List<Reservation> _items = [];
  @override
  Future<List<Reservation>> getMyReservations() async =>
      List.unmodifiable(_items);
  @override
  Future<Reservation> getReservation(String reservationId) async =>
      _items.firstWhere((x) => x.id == reservationId);
  @override
  Future<Reservation> submitReservation({
    required String tripId,
    required String formVersionId,
    required List<Participant> participants,
    required List<Answer> answers,
    required String idempotencyKey,
  }) async {
    final existing = _items.where((x) => x.id == idempotencyKey);
    if (existing.isNotEmpty) return existing.first;
    final now = DateTime.now().toUtc();
    final r = Reservation(
      id: idempotencyKey,
      referenceCode: 'SF-${idempotencyKey.substring(0, 4).toUpperCase()}',
      trip: FakeSafraData.trip,
      status: ReservationStatus.pendingReview,
      participants: List.unmodifiable(participants),
      answers: List.unmodifiable(answers),
      statusHistory: [
        StatusHistoryEntry(
          id: 'history-$idempotencyKey',
          toStatus: ReservationStatus.pendingReview,
          createdAt: now,
        ),
      ],
      submittedAt: now,
    );
    _items.add(r);
    return r;
  }

  @override
  Future<void> withdrawReservation(
    String reservationId, {
    String? reason,
  }) async {
    final i = _items.indexWhere((x) => x.id == reservationId);
    if (i < 0) return;
    final old = _items[i];
    _items[i] = Reservation(
      id: old.id,
      referenceCode: old.referenceCode,
      trip: old.trip,
      status: ReservationStatus.cancelledByTraveler,
      participants: old.participants,
      answers: old.answers,
      statusHistory: [
        ...old.statusHistory,
        StatusHistoryEntry(
          id: 'withdraw-$reservationId',
          fromStatus: old.status,
          toStatus: ReservationStatus.cancelledByTraveler,
          createdAt: DateTime.now().toUtc(),
          reason: reason,
        ),
      ],
      submittedAt: old.submittedAt,
    );
  }
}

final class FakeAnnouncementRepository implements AnnouncementRepository {
  @override
  Future<List<Announcement>> getForTrip(String tripId) async => [
    Announcement(
      id: 'announcement-1',
      tripId: tripId,
      title: 'Departure reminder',
      body: 'Please arrive 15 minutes early.',
      publishedAt: DateTime.utc(2026, 11, 10),
    ),
  ];
}

final class FakeNotificationRepository implements NotificationRepository {
  final List<NotificationItem> _items = [
    NotificationItem(
      id: 'notification-1',
      type: 'reservation_status',
      title: 'Reservation received',
      body: 'Your request is under review.',
      createdAt: DateTime.utc(2026, 11, 9),
      pushStatus: NotificationPushStatus.sent,
    ),
  ];
  @override
  Future<List<NotificationItem>> getInbox() async => List.unmodifiable(_items);
  @override
  Future<void> markRead(String notificationId) async {}
  @override
  Future<void> markAllRead() async {}
}

final class FakeTravelerProfileRepository implements TravelerProfileRepository {
  TravelerProfile _profile = const TravelerProfile(
    userId: 'traveler-1',
    fullName: 'Amina Benali',
    email: 'amina@example.com',
    phone: '+213555000000',
    homeWilayaCode: '16',
    homeCity: 'Algiers',
  );
  @override
  Future<TravelerProfile> getProfile() async => _profile;
  @override
  Future<TravelerProfile> updateProfile(TravelerProfile profile) async =>
      _profile = profile;
}
