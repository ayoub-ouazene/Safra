import 'package:flutter/foundation.dart';

import '../../auth/domain/auth_session.dart';
import 'safra_models.dart';

enum TripSort { earliest, priceLowToHigh, priceHighToLow, availability }

@immutable
class TravelerProfile {
  const TravelerProfile({
    required this.userId,
    required this.fullName,
    this.email,
    this.phone,
    this.homeWilayaCode,
    this.homeCity,
  });
  final String userId, fullName;
  final String? email, phone, homeWilayaCode, homeCity;
}

abstract interface class AuthRepository {
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
  });
  Future<void> signOut();
  Future<AuthResult> registerTraveler({
    required String fullName,
    required String identifier,
    required String password,
  });
  Future<void> requestPasswordReset(String identifier);
}

class AuthResult {
  const AuthResult({required this.userId, required this.accountType});
  final String userId;
  final AccountType accountType;
}

abstract interface class TripRepository {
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
  });
  Future<TripDetail> getTrip(String tripId);
  Future<DynamicFormVersion> getRegistrationForm(String tripId);
}

abstract interface class ReservationRepository {
  Future<List<Reservation>> getMyReservations();
  Future<Reservation> getReservation(String reservationId);
  Future<Reservation> submitReservation({
    required String tripId,
    required String formVersionId,
    required List<Participant> participants,
    required List<Answer> answers,
    required String idempotencyKey,
  });
  Future<void> withdrawReservation(String reservationId, {String? reason});
}

abstract interface class AnnouncementRepository {
  Future<List<Announcement>> getForTrip(String tripId);
}

abstract interface class NotificationRepository {
  Future<List<NotificationItem>> getInbox();
  Future<void> markRead(String notificationId);
  Future<void> markAllRead();
}

abstract interface class TravelerProfileRepository {
  Future<TravelerProfile> getProfile();
  Future<TravelerProfile> updateProfile(TravelerProfile profile);
}
