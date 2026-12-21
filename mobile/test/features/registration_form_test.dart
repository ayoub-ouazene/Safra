import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/data/models/registration_models.dart';
import 'package:mobile/features/booking_form/registration_form_page.dart';
import 'package:mobile/features/booking_form/dynamic_answers.dart';
import 'package:mobile/features/reservations/review_reservation_page.dart';
import 'package:mobile/data/models/profile_models.dart';
import 'package:mobile/providers/form_providers.dart';
import 'package:mobile/providers/profile_providers.dart';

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
        {
          'id': 'phone-field',
          'form_version_id': 'version-id',
          'label': 'Phone number',
          'field_type': 'phone',
          'answer_scope': 'participant',
          'is_required': true,
          'is_active': true,
          'options_json': <dynamic>[],
          'validation_json': <String, dynamic>{'max_length': 10},
          'allowed_mime_types': <String>[],
          'max_file_count': null,
        },
        {
          'id': 'email-field',
          'form_version_id': 'version-id',
          'label': 'Contact email',
          'field_type': 'email',
          'answer_scope': 'booking',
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
          identityProvider.overrideWith(
            (ref) async => const Identity(
              userId: 'traveler',
              accountType: 'traveler',
              accountStatus: 'active',
              email: 'traveler@example.com',
            ),
          ),
          travelerProfileProvider.overrideWith(
            (ref) async => const TravelerProfile(
              fullName: 'Test Traveler',
              phone: '+213555123456',
            ),
          ),
        ],
        child: MaterialApp(
          home: RegistrationFormPage(tripId: trip.id, trip: trip),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Agency questions'), findsOneWidget);
    final primaryName = find.widgetWithText(
      TextFormField,
      'Primary participant full name *',
    );
    final optionalPhone = find.widgetWithText(TextFormField, 'Phone number');
    expect(primaryName, findsOneWidget);
    expect(optionalPhone, findsOneWidget);
    expect(
      tester
          .widgetList<DynamicAnswers>(find.byType(DynamicAnswers))
          .map((answers) => answers.fields.map((field) => field.id).toList()),
      [
        ['email-field'],
        ['field-id', 'phone-field'],
      ],
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Register as me'),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Register as me'));
    await tester.pump();
    final answers = tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    );
    expect(
      answers.any((field) => field.initialValue == 'traveler@example.com'),
      isTrue,
    );
    expect(answers.any((field) => field.initialValue == '0555123456'), isTrue);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!
          .text,
      'Test Traveler',
    );
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(1))
          .controller!
          .text,
      '0555123456',
    );
    await tester.ensureVisible(find.byType(CheckboxListTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.ensureVisible(find.text('Review reservation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review reservation'));
    await tester.pump();
    expect(find.text('Review Reservation'), findsNothing);
    expect(find.text('Trip Registration'), findsOneWidget);

    final passport = find.widgetWithText(TextFormField, 'Passport number *');
    await tester.ensureVisible(passport);
    await tester.enterText(passport, 'A123456');
    await tester.ensureVisible(optionalPhone);
    await tester.enterText(optionalPhone, '');
    await tester.ensureVisible(primaryName);
    await tester.enterText(primaryName, '');
    final next = find.text('Review reservation');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('Enter your full name.'), findsOneWidget);
    await tester.ensureVisible(primaryName);
    await tester.enterText(primaryName, 'Test Traveler');
    await tester.ensureVisible(next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    final review = tester.widget<ReviewReservationPage>(
      find.byType(ReviewReservationPage),
    );
    expect(review.participants.single.phone, isNull);
    expect(
      review.participantAnswersByOrder.single.map(
        (answer) => answer['field_id'],
      ),
      ['field-id', 'phone-field'],
    );
  });

  test('local Algerian phone is normalized for reservation payloads', () {
    expect(normalizedFormPhone('0555 12 34 56'), '+213555123456');
    expect(normalizedFormPhone('0655-12-34-56'), '+213655123456');
    expect(normalizedFormPhone('0755 12 34 56'), '+213755123456');
    expect(normalizedFormPhone('12345'), isNull);
    expect(formPhoneAnswer('0555 12 34 56'), '0555123456');
    expect(formPhoneAnswer('+213555123456'), '0555123456');
  });
}
