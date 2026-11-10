import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../auth/domain/auth_session.dart';
import '../domain/repositories.dart';
import '../domain/safra_models.dart';

/// A deterministic, development-only data store. It never calls a network API.
final class DevelopmentMockStore {
  DevelopmentMockStore({SharedPreferences? preferences})
    : _preferences = preferences {
    resetSync();
    _restoreSync();
  }

  static const snapshotKey = 'safra_development_mock_snapshot_v1';
  final SharedPreferences? _preferences;
  late List<TripDetail> trips;
  late List<DynamicFormVersion> forms;
  late List<Reservation> reservations;
  late List<Announcement> announcements;
  late List<NotificationItem> notifications;
  late TravelerProfile profile;
  String language = 'fr';
  int _sequence = 100;

  void resetSync() {
    final verified = const AgencySummary(
      id: 'agency-verified',
      name: 'Sahara Horizons',
      verificationStatus: VerificationStatus.verified,
      description: 'Circuits locaux accompagnés en Algérie.',
      contactPhone: '+213550100001',
    );
    final unverified = const AgencySummary(
      id: 'agency-unverified',
      name: 'Atlas Voyages',
      verificationStatus: VerificationStatus.unverified,
      description: 'Découvertes culturelles et nature.',
      contactPhone: '+213550100002',
    );
    final routes = <List<String>>[
      ['16', 'Alger', '31', 'Oran'],
      ['31', 'Oran', '13', 'Tlemcen'],
      ['16', 'Alger', '06', 'Béjaïa'],
      ['06', 'Béjaïa', '15', 'Tizi Ouzou'],
      ['25', 'Constantine', '05', 'Batna'],
      ['19', 'Sétif', '18', 'Jijel'],
      ['23', 'Annaba', '21', 'Skikda'],
      ['09', 'Blida', '42', 'Tipaza'],
      ['01', 'Adrar', '49', 'Timimoun'],
      ['16', 'Alger', '01', 'Timimoun'],
      ['30', 'Ouargla', '47', 'Ghardaïa'],
      ['07', 'Biskra', '39', 'El Oued'],
    ];
    final titles = <String>[
      'Escapade côte ouest',
      'Patrimoine de Tlemcen',
      'Week-end Béjaïa',
      'Montagnes de Kabylie',
      'Aurès et balcons de Batna',
      'Jijel entre mer et forêt',
      'Côte orientale',
      'Tipaza antique',
      'Oasis d’Adrar',
      'Dunes de Timimoun',
      'Ghardaïa authentique',
      'Oasis et palmeraies',
    ];
    final prices = <double>[
      12000,
      16500,
      14500,
      11000,
      18000,
      15500,
      13500,
      9500,
      26000,
      24000,
      19000,
      17000,
    ];
    trips = List.generate(12, (i) {
      final r = routes[i];
      final agency = i.isEven ? verified : unverified;
      final start = DateTime.utc(2026, 12, 5 + i, 6);
      final days = 2 + (i % 4);
      final capacity = 12 + (i % 4) * 4;
      final confirmed = i == 1 ? capacity : (i % 7) + 2;
      final location = (String code, String city, String place) =>
          TripLocation(wilayaCode: code, city: city, location: place);
      return TripDetail(
        id: 'trip-${i + 1}',
        title: titles[i],
        categoryCode: i % 3 == 0
            ? 'culture'
            : (i % 3 == 1 ? 'nature' : 'sahara'),
        departure: location(r[0], r[1], 'Agence de départ'),
        destination: location(r[2], r[3], 'Centre-ville'),
        startsAt: start,
        endsAt: start.add(Duration(days: days - 1, hours: 11)),
        durationDays: days,
        pricePerPersonDzd: prices[i],
        capacity: capacity,
        confirmedSeats: confirmed,
        availableSeats: capacity - confirmed,
        agency: agency,
        coverImage: TripMedia(
          id: 'media-${i + 1}',
          url: 'assets/images/trips/trip${(i % 2) + 1}.jpg',
          isCover: true,
          altText: titles[i],
        ),
        description: 'Une expérience authentique de ${r[3]} et ses environs.',
        media: [
          TripMedia(
            id: 'media-${i + 1}-extra',
            url: 'assets/images/trips/trip${(i % 2) + 1}.jpg',
            isCover: false,
          ),
        ],
        includedServices: const ['Transport', 'Petit déjeuner'],
        excludedServices: const ['Dépenses personnelles'],
        allowCompanions: i % 2 == 0,
        maxParticipantsPerReservation: i % 2 == 0 ? 4 : 1,
      );
    });
    forms = trips
        .map(
          (t) => DynamicFormVersion(
            id: 'form-${t.id}',
            tripId: t.id,
            versionNumber: 1,
            title: 'Informations voyageurs',
            status: FormVersionStatus.published,
            isCurrent: true,
            fields: const [
              DynamicFormField(
                id: 'field-full-name',
                fieldKey: 'full_name',
                label: 'Nom complet',
                fieldType: FormFieldType.text,
                answerScope: AnswerScope.participant,
                isRequired: true,
                sortOrder: 0,
              ),
              DynamicFormField(
                id: 'field-diet',
                fieldKey: 'diet',
                label: 'Préférences alimentaires',
                fieldType: FormFieldType.text,
                answerScope: AnswerScope.participant,
                isRequired: false,
                sortOrder: 1,
              ),
            ],
          ),
        )
        .toList();
    profile = const TravelerProfile(
      userId: 'traveler-1',
      fullName: 'Amina Benali',
      email: 'amina@example.com',
      phone: '+213555000000',
      homeWilayaCode: '16',
      homeCity: 'Alger',
    );
    reservations = [
      _seedReservation(trips[0], ReservationStatus.confirmed),
      _seedReservation(trips[1], ReservationStatus.waitlisted),
      _seedReservation(trips[2], ReservationStatus.rejected),
      _seedReservation(trips[3], ReservationStatus.cancelledByTraveler),
    ];
    announcements = [
      Announcement(
        id: 'announcement-1',
        tripId: trips[0].id,
        title: 'Rendez-vous confirmé',
        body: 'Merci d’arriver 15 minutes avant le départ.',
        publishedAt: DateTime.utc(2026, 11, 9),
      ),
    ];
    notifications = [
      NotificationItem(
        id: 'notification-1',
        type: 'reservation_status',
        title: 'Réservation confirmée',
        body: 'Votre réservation est confirmée.',
        createdAt: DateTime.utc(2026, 11, 9),
        pushStatus: NotificationPushStatus.sent,
        relatedTripId: trips[0].id,
      ),
      NotificationItem(
        id: 'notification-2',
        type: 'announcement',
        title: 'Nouvelle annonce',
        body: 'Une annonce est disponible.',
        createdAt: DateTime.utc(2026, 11, 8),
        pushStatus: NotificationPushStatus.queued,
        relatedTripId: trips[0].id,
      ),
    ];
    language = 'fr';
    _sequence = 100;
  }

  Reservation _seedReservation(TripSummary trip, ReservationStatus status) {
    final id = 'reservation-${++_sequence}';
    final now = DateTime.utc(2026, 11, 8);
    final participant = Participant(
      id: 'participant-$id',
      fullName: profile.fullName,
      isPrimary: true,
      phone: profile.phone,
      email: profile.email,
    );
    return Reservation(
      id: id,
      referenceCode: 'SF-${_sequence}',
      trip: trip,
      status: status,
      participants: [participant],
      answers: const [
        Answer(id: 'answer-seed', fieldId: 'field-diet', value: 'Aucune'),
      ],
      statusHistory: [
        StatusHistoryEntry(
          id: 'history-$id',
          toStatus: ReservationStatus.pendingReview,
          createdAt: now,
        ),
        StatusHistoryEntry(
          id: 'history-$id-$status',
          fromStatus: ReservationStatus.pendingReview,
          toStatus: status,
          createdAt: now.add(const Duration(hours: 1)),
        ),
      ],
      submittedAt: now,
    );
  }

  Future<void> persist() async {
    final p = _preferences;
    if (p == null) return;
    await p.setString(
      snapshotKey,
      jsonEncode({
        'trips': trips.map((x) => x.toJson()).toList(),
        'forms': forms.map((x) => x.toJson()).toList(),
        'reservations': reservations.map((x) => x.toJson()).toList(),
        'announcements': announcements.map((x) => x.toJson()).toList(),
        'notifications': notifications.map((x) => x.toJson()).toList(),
        'profile': profile.toJson(),
        'language': language,
      }),
    );
  }

  void _restoreSync() {
    final raw = _preferences?.getString(snapshotKey);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    trips = (j['trips'] as List)
        .map((x) => TripDetail.fromJson(Map<String, dynamic>.from(x)))
        .toList();
    forms = (j['forms'] as List)
        .map((x) => DynamicFormVersion.fromJson(Map<String, dynamic>.from(x)))
        .toList();
    reservations = (j['reservations'] as List)
        .map((x) => Reservation.fromJson(Map<String, dynamic>.from(x)))
        .toList();
    announcements = (j['announcements'] as List)
        .map((x) => Announcement.fromJson(Map<String, dynamic>.from(x)))
        .toList();
    notifications = (j['notifications'] as List)
        .map((x) => NotificationItem.fromJson(Map<String, dynamic>.from(x)))
        .toList();
    profile = TravelerProfile.fromJson(
      Map<String, dynamic>.from(j['profile'] as Map),
    );
    language = j['language'] as String? ?? 'fr';
  }

  Future<void> restore() async => _restoreSync();
}

final class FakeTripRepository implements TripRepository {
  FakeTripRepository({DevelopmentMockStore? store})
    : store = store ?? DevelopmentMockStore();
  final DevelopmentMockStore store;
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
    var r = store.trips
        .where(
          (t) =>
              (departureWilayaCode == null ||
                  t.departure.wilayaCode == departureWilayaCode) &&
              (destinationWilayaCode == null ||
                  t.destination.wilayaCode == destinationWilayaCode) &&
              (categoryCode == null || t.categoryCode == categoryCode) &&
              (startsAfter == null || t.startsAt.isAfter(startsAfter)) &&
              (minDurationDays == null || t.durationDays >= minDurationDays) &&
              (maxDurationDays == null || t.durationDays <= maxDurationDays) &&
              (minPriceDzd == null || t.pricePerPersonDzd >= minPriceDzd) &&
              (maxPriceDzd == null || t.pricePerPersonDzd <= maxPriceDzd) &&
              (!availableOnly || t.availableSeats > 0) &&
              t.status == TripStatus.published,
        )
        .toList();
    r.sort(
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
    return r;
  }

  @override
  Future<TripDetail> getTrip(String tripId) async =>
      store.trips.firstWhere((x) => x.id == tripId);
  @override
  Future<DynamicFormVersion> getRegistrationForm(String tripId) async =>
      store.forms.firstWhere((x) => x.tripId == tripId && x.isCurrent);
}

final class FakeReservationRepository
    implements
        ReservationRepository,
        AgencyReservationRepository,
        DevelopmentMockOperations {
  FakeReservationRepository({DevelopmentMockStore? store, bool seedData = true})
    : store = store ?? DevelopmentMockStore();
  final DevelopmentMockStore store;
  @override
  Future<List<Reservation>> getMyReservations() async =>
      List.unmodifiable(store.reservations);
  @override
  Future<Reservation> getReservation(String id) async =>
      store.reservations.firstWhere((x) => x.id == id);
  @override
  Future<Reservation> submitReservation({
    required String tripId,
    required String formVersionId,
    required List<Participant> participants,
    required List<Answer> answers,
    required String idempotencyKey,
  }) async {
    final old = store.reservations.where((x) => x.id == idempotencyKey);
    if (old.isNotEmpty) return old.first;
    final trip = store.trips.firstWhere((x) => x.id == tripId);
    final form = store.forms.firstWhere((x) => x.id == formVersionId);
    if (form.tripId != tripId ||
        form.status != FormVersionStatus.published ||
        !form.isCurrent) {
      throw ArgumentError('Invalid form version');
    }
    if (participants.isEmpty ||
        participants.where((x) => x.isPrimary).length != 1) {
      throw ArgumentError('Exactly one primary participant is required');
    }
    if (participants.length > trip.maxParticipantsPerReservation ||
        (!trip.allowCompanions && participants.length > 1)) {
      throw StateError('Companions are not allowed');
    }
    if (participants.length > trip.availableSeats) {
      throw StateError('Not enough available seats');
    }
    final participantIds = participants.map((x) => x.id).toSet();
    for (final answer in answers) {
      final matchingFields = form.fields.where((x) => x.id == answer.fieldId);
      final field = matchingFields.isEmpty ? null : matchingFields.first;
      if (field == null ||
          (answer.participantId != null &&
              !participantIds.contains(answer.participantId))) {
        throw ArgumentError('Invalid answer');
      }
      final missing =
          answer.value == null ||
          (answer.value is String && (answer.value as String).trim().isEmpty) ||
          (answer.value is List && (answer.value as List).isEmpty);
      if (field.isRequired && missing)
        throw ArgumentError('Required answer missing');
    }
    for (final field in form.fields.where((x) => x.isRequired)) {
      final scoped = field.answerScope == AnswerScope.booking
          ? answers.any((x) => x.fieldId == field.id && x.participantId == null)
          : participants.every(
              (p) => field.fieldKey == 'full_name'
                  ? p.fullName.trim().isNotEmpty ||
                        answers.any(
                          (x) =>
                              x.fieldId == field.id && x.participantId == p.id,
                        )
                  : answers.any(
                      (x) => x.fieldId == field.id && x.participantId == p.id,
                    ),
            );
      if (!scoped) throw ArgumentError('Required answer missing');
    }
    final now = DateTime.now().toUtc();
    final r = Reservation(
      id: idempotencyKey,
      referenceCode:
          'SF-${idempotencyKey.substring(0, idempotencyKey.length > 4 ? 4 : idempotencyKey.length).toUpperCase()}',
      trip: trip,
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
    store.reservations.add(r);
    await store.persist();
    return r;
  }

  @override
  Future<void> withdrawReservation(String id, {String? reason}) async {
    final i = store.reservations.indexWhere((x) => x.id == id);
    if (i < 0) return;
    store.reservations[i] = _transition(
      store.reservations[i],
      ReservationStatus.cancelledByTraveler,
      reason,
    );
    await store.persist();
  }

  @override
  Future<List<Reservation>> getWaitlist(String tripId) async =>
      store.reservations
          .where(
            (x) =>
                x.trip.id == tripId && x.status == ReservationStatus.waitlisted,
          )
          .toList()
        ..sort((a, b) => a.submittedAt.compareTo(b.submittedAt));

  @override
  Future<Reservation> reviewReservation(
    String id,
    ReservationStatus decision, {
    String? reason,
  }) async {
    if (![
      ReservationStatus.confirmed,
      ReservationStatus.rejected,
      ReservationStatus.waitlisted,
    ].contains(decision))
      throw ArgumentError('Invalid agency decision');
    final i = store.reservations.indexWhere((x) => x.id == id);
    if (i < 0) throw StateError('Reservation not found');
    final old = store.reservations[i];
    if (decision == ReservationStatus.confirmed &&
        old.trip.availableSeats < old.participants.length)
      throw StateError('Trip capacity exceeded');
    if (decision == ReservationStatus.waitlisted) {
      final position =
          store.reservations
              .where(
                (x) =>
                    x.trip.id == old.trip.id &&
                    x.status == ReservationStatus.waitlisted,
              )
              .length +
          1;
      store.reservations[i] = _transition(
        old,
        decision,
        reason,
        waitlistPosition: position,
      );
      await store.persist();
      return store.reservations[i];
    }
    final next = _transition(old, decision, reason);
    store.reservations[i] = next;
    await store.persist();
    return next;
  }

  Reservation _transition(
    Reservation old,
    ReservationStatus next,
    String? reason, {
    int? waitlistPosition,
  }) => Reservation(
    id: old.id,
    referenceCode: old.referenceCode,
    trip: old.trip,
    status: next,
    participants: old.participants,
    answers: old.answers,
    statusHistory: [
      ...old.statusHistory,
      StatusHistoryEntry(
        id: 'history-${old.id}-${next.name}',
        fromStatus: old.status,
        toStatus: next,
        createdAt: DateTime.now().toUtc(),
        reason: reason,
      ),
    ],
    submittedAt: old.submittedAt,
    waitlistPosition: waitlistPosition,
  );
  @override
  Future<Announcement> publishAnnouncement({
    required String tripId,
    required String title,
    required String body,
    bool isUrgent = false,
  }) async {
    final a = Announcement(
      id: 'announcement-${++store._sequence}',
      tripId: tripId,
      title: title,
      body: body,
      publishedAt: DateTime.now().toUtc(),
      isUrgent: isUrgent,
    );
    store.announcements.add(a);
    await store.persist();
    return a;
  }

  @override
  Future<NotificationItem> createNotification({
    required String type,
    required String title,
    required String body,
    String? relatedTripId,
    String? relatedReservationId,
  }) async {
    final n = NotificationItem(
      id: 'notification-${++store._sequence}',
      type: type,
      title: title,
      body: body,
      createdAt: DateTime.now().toUtc(),
      pushStatus: NotificationPushStatus.queued,
      relatedTripId: relatedTripId,
      relatedReservationId: relatedReservationId,
    );
    store.notifications.add(n);
    await store.persist();
    return n;
  }

  @override
  Future<void> resetDevelopmentData() async {
    store.resetSync();
    await store.persist();
  }

  @override
  Future<void> setLanguage(String code) async {
    store.language = code;
    await store.persist();
  }

  @override
  Future<String> getLanguage() async => store.language;
}

final class FakeAnnouncementRepository
    implements AnnouncementRepository, AgencyAnnouncementRepository {
  FakeAnnouncementRepository({DevelopmentMockStore? store})
    : store = store ?? DevelopmentMockStore();
  final DevelopmentMockStore store;
  @override
  Future<List<Announcement>> getForTrip(String tripId) async =>
      List.unmodifiable(store.announcements.where((x) => x.tripId == tripId));

  @override
  Future<Announcement> publishAnnouncement({
    required String tripId,
    required String title,
    required String body,
    bool isUrgent = false,
  }) async {
    final a = Announcement(
      id: 'announcement-${++store._sequence}',
      tripId: tripId,
      title: title,
      body: body,
      publishedAt: DateTime.now().toUtc(),
      isUrgent: isUrgent,
    );
    store.announcements.add(a);
    await store.persist();
    return a;
  }
}

final class FakeNotificationRepository
    implements NotificationRepository, DevelopmentMockOperations {
  FakeNotificationRepository({DevelopmentMockStore? store})
    : store = store ?? DevelopmentMockStore();
  final DevelopmentMockStore store;
  @override
  Future<List<NotificationItem>> getInbox() async =>
      List.unmodifiable(store.notifications);
  @override
  Future<void> markRead(String id) async {
    final i = store.notifications.indexWhere((x) => x.id == id);
    if (i >= 0) {
      final n = store.notifications[i];
      store.notifications[i] = NotificationItem(
        id: n.id,
        type: n.type,
        title: n.title,
        body: n.body,
        createdAt: n.createdAt,
        pushStatus: n.pushStatus,
        readAt: DateTime.now().toUtc(),
        relatedTripId: n.relatedTripId,
        relatedReservationId: n.relatedReservationId,
        relatedAnnouncementId: n.relatedAnnouncementId,
      );
      await store.persist();
    }
  }

  @override
  Future<void> markAllRead() async {
    for (final n in store.notifications) {
      await markRead(n.id);
    }
  }

  @override
  Future<Reservation> reviewReservation(
    String id,
    ReservationStatus d, {
    String? reason,
  }) => throw UnsupportedError('Use reservation repository');
  @override
  Future<Announcement> publishAnnouncement({
    required String tripId,
    required String title,
    required String body,
    bool isUrgent = false,
  }) => throw UnsupportedError('Use announcement repository');
  @override
  Future<NotificationItem> createNotification({
    required String type,
    required String title,
    required String body,
    String? relatedTripId,
    String? relatedReservationId,
  }) async {
    final n = NotificationItem(
      id: 'notification-${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      title: title,
      body: body,
      createdAt: DateTime.now().toUtc(),
      pushStatus: NotificationPushStatus.queued,
      relatedTripId: relatedTripId,
      relatedReservationId: relatedReservationId,
    );
    store.notifications.add(n);
    await store.persist();
    return n;
  }

  @override
  Future<void> resetDevelopmentData() async {
    store.resetSync();
    await store.persist();
  }

  @override
  Future<void> setLanguage(String code) async {
    store.language = code;
    await store.persist();
  }

  @override
  Future<String> getLanguage() async => store.language;
}

final class FakeTravelerProfileRepository implements TravelerProfileRepository {
  FakeTravelerProfileRepository({DevelopmentMockStore? store})
    : store = store ?? DevelopmentMockStore();
  final DevelopmentMockStore store;
  @override
  Future<TravelerProfile> getProfile() async => store.profile;
  @override
  Future<TravelerProfile> updateProfile(TravelerProfile profile) async {
    store.profile = profile;
    await store.persist();
    return profile;
  }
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
