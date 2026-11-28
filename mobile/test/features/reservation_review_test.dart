import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/features/companions/participant_draft.dart';
import 'package:mobile/features/reservations/review_reservation_page.dart';

void main() {
  testWidgets('review page displays submitted traveler and trip data', (
    tester,
  ) async {
    final trip = Trip(
      id: 'trip-id',
      title: 'Test trip',
      description: '',
      categoryCode: 'hiking',
      departureWilayaCode: '16',
      departureCity: 'Algiers',
      departureLocation: 'Start',
      destinationWilayaCode: '01',
      destinationCity: 'Adrar',
      destinationLocation: 'End',
      startsAt: DateTime(2027),
      endsAt: DateTime(2027, 1, 2),
      durationDays: 2,
      pricePerPersonDzd: '1000',
      capacity: 10,
      allowCompanions: false,
      maxParticipantsPerReservation: 1,
      includedServices: const [],
      excludedServices: const [],
      scheduleDescription: null,
      requirementsDescription: null,
      status: 'published',
      publishedAt: DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewReservationPage(
          tripId: trip.id,
          formVersionId: 'form-version-id',
          trip: trip,
          participants: [ParticipantDraft(fullName: 'Test traveler')],
          participantAnswersByOrder: const [[]],
          bookingAnswers: const [],
          bookingFileIds: const {},
        ),
      ),
    );

    expect(find.text('Review Reservation'), findsOneWidget);
    expect(find.textContaining('Test trip'), findsOneWidget);
    expect(find.text('Test traveler'), findsOneWidget);
    expect(find.text('Submit Reservation Request'), findsOneWidget);
  });
}
