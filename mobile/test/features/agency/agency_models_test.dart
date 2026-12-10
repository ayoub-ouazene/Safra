import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/agency/agency_models.dart';

void main() {
  test('maps an agency profile response', () {
    final profile = AgencyProfile.fromJson({
      'agency_id': 'agency-1',
      'agency_name': 'Nomad Algeria',
      'contact_phone_e164': '+213555123456',
      'verification_status': 'unverified',
      'contact_email': 'hello@example.com',
      'wilaya_code': '16',
      'city': 'Algiers',
      'address_text': 'Station road',
      'description': 'Domestic trips',
      'website_url': 'https://example.com',
    });

    expect(profile.id, 'agency-1');
    expect(profile.name, 'Nomad Algeria');
    expect(profile.verificationStatus, 'unverified');
    expect(profile.city, 'Algiers');
    expect(profile.wilayaCode, '16');
    expect(profile.website, 'https://example.com');
  });

  test('maps a reservation list item', () {
    final reservation = AgencyReservation.fromListJson({
      'id': 'reservation-1',
      'reference_code': 'SFR-0001',
      'status': 'pending_review',
      'seat_count': 2,
      'submitted_at': '2026-11-26T10:00:00Z',
      'trip_id': 'trip-1',
      'booker_user_id': 'booker-1',
    });

    expect(reservation.referenceCode, 'SFR-0001');
    expect(reservation.status, 'pending_review');
    expect(reservation.seatCount, 2);
    expect(reservation.tripId, 'trip-1');
    expect(reservation.bookerUserId, 'booker-1');
  });

  test('maps a reservation decision response with nested trip data', () {
    final reservation = AgencyReservation.fromDetailJson({
      'id': 'reservation-1',
      'reference_code': 'SFR-0001',
      'status': 'confirmed',
      'seat_count': 2,
      'submitted_at': '2026-11-26T10:00:00Z',
      'trip': {
        'id': 'trip-1',
        'title': 'Timimoun trek',
        'destination_wilaya_code': '01',
        'destination_city': 'Adrar',
        'starts_at': '2026-12-01T08:00:00Z',
        'ends_at': '2026-12-03T18:00:00Z',
      },
      'participants': [
        {
          'id': 'participant-1',
          'participant_order': 1,
          'is_primary': true,
          'full_name': 'Amina Benali',
          'phone_e164': '+213555123456',
          'email': 'amina@example.com',
        },
      ],
      'status_history': [
        {
          'from_status': 'pending_review',
          'to_status': 'confirmed',
          'reason': null,
          'created_at': '2026-11-26T11:00:00Z',
        },
      ],
      'next_action': 'Prepare for the trip.',
    });

    expect(reservation.status, 'confirmed');
    expect(reservation.tripId, 'trip-1');
    expect(reservation.tripTitle, 'Timimoun trek');
    expect(reservation.participants.single.fullName, 'Amina Benali');
    expect(reservation.statusHistory.single.status, 'confirmed');
  });

  test('maps form and announcement data', () {
    final form = AgencyForm.fromJson({
      'id': 'form-1',
      'trip_id': 'trip-1',
      'version_number': 1,
      'title': 'Registration',
      'instructions': 'Complete all fields.',
      'version_status': 'draft',
      'is_current': false,
      'published_at': null,
      'fields': [
        {
          'id': 'field-1',
          'form_version_id': 'form-1',
          'field_key': 'full_name',
          'label': 'Full name',
          'help_text': null,
          'placeholder': null,
          'field_type': 'text',
          'answer_scope': 'participant',
          'is_required': true,
          'options_json': [],
          'validation_json': {},
          'allowed_mime_types': [],
          'max_file_count': null,
          'sort_order': 0,
          'is_active': true,
        },
      ],
    });
    final announcement = AgencyAnnouncement.fromJson({
      'id': 'announcement-1',
      'trip_id': 'trip-1',
      'agency_id': 'agency-1',
      'author_user_id': 'owner-1',
      'title': 'Meeting point update',
      'body': 'Meet at gate 2.',
      'is_urgent': true,
      'announcement_status': 'published',
      'published_at': '2026-11-26T12:00:00Z',
    });

    expect(form.fields.single.fieldKey, 'full_name');
    expect(form.fields.single.isRequired, isTrue);
    expect(announcement.isUrgent, isTrue);
    expect(announcement.status, 'published');
  });
}
