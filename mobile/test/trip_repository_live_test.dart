import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/data/repositories/trips_repository.dart';
import 'package:dio/dio.dart';

void main() {
  test(
    'parses a paginated API trip and requests selected sort/filter values',
    () async {
      final calls = <Uri>[];
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls.add(options.uri);
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: jsonDecode('''{
        "items":[{"trip":{"id":"trip-1","agency_id":"agency-1","title":"Sahara","description":"A trip","category_code":"sahara","departure_wilaya_code":"16","departure_city":"Algiers","departure_location":"Station","destination_wilaya_code":"01","destination_city":"Adrar","destination_location":"Camp","starts_at":"2027-01-01T08:00:00Z","ends_at":"2027-01-03T17:00:00Z","duration_days":3,"price_per_person_dzd":"12000.00","capacity":2,"allow_companions":false,"max_participants_per_reservation":1,"included_services":[],"excluded_services":[],"schedule_description":null,"requirements_description":null,"status":"published","published_at":"2026-11-01T08:00:00Z"},"cover_image_url":"https://res.cloudinary.com/test/image/upload/cover.jpg","confirmed_seats":0,"available_seats":2,"agency_name":"Agency","agency_verification_status":"unverified"}],"total":1,"limit":20,"offset":0,"min_price_dzd":"12000.00","max_price_dzd":"12000.00","has_more":false
      }'''),
              ),
            );
          },
        ),
      );
      final result = await TripsRepository(dio).listPublicTrips(
        query: 'Sahara',
        sortBy: 'price_low_to_high',
        durationDays: 3,
      );
      expect(result, isA<TripSearchPage>());
      expect(result.items.single.trip.title, 'Sahara');
      expect(result.total, 1);
      expect(
        result.items.single.coverImageUrl,
        'https://res.cloudinary.com/test/image/upload/cover.jpg',
      );
      expect(calls.single.queryParameters['query'], 'Sahara');
      expect(calls.single.queryParameters['sort_by'], 'price_low_to_high');
      expect(calls.single.queryParameters['duration_days'], '3');
    },
  );
}
