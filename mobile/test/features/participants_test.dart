import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/features/companions/participant_draft.dart';
import 'package:mobile/features/companions/participants_page.dart';

void main() {
  testWidgets('participants page starts without fabricated companions', (
    tester,
  ) async {
    final trip = Trip(
      id: 'trip-id',
      title: 'Trip',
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
      allowCompanions: true,
      maxParticipantsPerReservation: 3,
      includedServices: const [],
      excludedServices: const [],
      scheduleDescription: null,
      requirementsDescription: null,
      status: 'published',
      publishedAt: DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ParticipantsPage(
          tripId: trip.id,
          formVersionId: 'form-version-id',
          trip: trip,
          primary: ParticipantDraft(fullName: 'Traveler'),
          primaryAnswers: const [],
          bookingAnswers: const [],
          bookingFileIds: const {},
          participantLimit: 3,
        ),
      ),
    );

    expect(find.text('Travel together'), findsOneWidget);
    expect(find.text('Traveler'), findsOneWidget);
    expect(find.text('Companion 1'), findsNothing);
    await tester.tap(find.text('Add companion'));
    await tester.pump();
    expect(find.text('Companion 1'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Full name *'), findsOneWidget);
    expect(find.text('Phone number'), findsNothing);
    final review = find.text('Review Reservation');
    await tester.ensureVisible(review);
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Enter a full name.'), findsOneWidget);
    expect(find.byType(ParticipantsPage), findsOneWidget);
  });
}
