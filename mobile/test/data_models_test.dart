import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/auth_models.dart';
import 'package:mobile/data/models/trip_models.dart';

void main() {
  test('parses the backend auth response contract', () {
    final auth = AuthResponse.fromJson({
      'access_token': 'access',
      'refresh_token': 'refresh',
      'token_type': 'bearer',
      'expires_in': 900,
      'account_type': 'traveler',
    });

    expect(auth.accessToken, 'access');
    expect(auth.accountType, 'traveler');
    expect(auth.expiresIn, 900);
  });

  test('parses nested public trip search results', () {
    final result = TripSearchResult.fromJson({
      'trip': {
        'id': 'trip-1',
        'title': 'Timimoun Red Oasis Trek',
        'description': 'A desert trip',
        'category_code': 'sahara',
        'departure_wilaya_code': '16',
        'departure_city': 'Algiers',
        'departure_location': 'Ruisseau',
        'destination_wilaya_code': '01',
        'destination_city': 'Adrar',
        'destination_location': 'Timimoun',
        'starts_at': '2026-11-14T05:00:00Z',
        'ends_at': '2026-11-16T17:00:00Z',
        'duration_days': 3,
        'price_per_person_dzd': '18500.00',
        'capacity': 24,
        'allow_companions': true,
        'max_participants_per_reservation': 4,
        'included_services': ['Transport'],
        'excluded_services': [],
        'schedule_description': null,
        'requirements_description': null,
        'status': 'published',
        'published_at': '2026-10-01T10:00:00Z',
      },
      'confirmed_seats': 18,
      'available_seats': 6,
      'agency_name': 'Nomad Algeria',
      'agency_verification_status': 'unverified',
    });

    expect(result.trip.title, 'Timimoun Red Oasis Trek');
    expect(result.availableSeats, 6);
    expect(result.agencyName, 'Nomad Algeria');
  });
}
