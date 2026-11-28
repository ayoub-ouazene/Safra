import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/data/models/registration_models.dart';
import 'package:mobile/features/booking_form/registration_form_page.dart';
import 'package:mobile/providers/form_providers.dart';

void main() {
  testWidgets('published form blocks missing required participant answer', (
    tester,
  ) async {
    final trip = Trip.fromJson({
      'id': 'trip-id',
      'title': 'Backend trip',
      'description': '',
      'category_code': 'sahara',
      'departure_wilaya_code': '16',
      'departure_city': 'Algiers',
      'departure_location': 'Station',
      'destination_wilaya_code': '01',
      'destination_city': 'Adrar',
      'destination_location': 'Camp',
      'starts_at': '2027-01-01T08:00:00Z',
      'ends_at': '2027-01-03T08:00:00Z',
      'duration_days': 3,
      'price_per_person_dzd': '12000.00',
      'capacity': 8,
      'allow_companions': false,
      'max_participants_per_reservation': 1,
      'included_services': <String>[],
      'excluded_services': <String>[],
      'schedule_description': null,
      'requirements_description': null,
      'status': 'published',
      'published_at': '2026-11-01T08:00:00Z',
    });
    final form = RegistrationForm.fromJson({
      'id': 'version-id',
      'trip_id': 'trip-id',
      'title': 'Agency questions',
      'instructions': 'Provide your details',
      'fields': [
        {
          'id': 'field-id',
          'form_version_id': 'version-id',
          'label': 'Passport number',
          'field_type': 'text',
          'answer_scope': 'participant',
          'is_required': true,
          'is_active': true,
          'options_json': <dynamic>[],
          'validation_json': <String, dynamic>{},
          'allowed_mime_types': <String>[],
          'max_file_count': null,
        },
      ],
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          publicRegistrationFormProvider('trip-id')
              .overrideWith((ref) async => form),
        ],
        child: MaterialApp(
          home: RegistrationFormPage(tripId: trip.id, trip: trip),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Agency questions'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Traveler');
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.ensureVisible(find.text('Review reservation'));
    await tester.tap(find.text('Review reservation'));
    await tester.pump();
    expect(find.text('Review Reservation'), findsNothing);
    expect(find.text('Trip Registration'), findsOneWidget);
  });
}
