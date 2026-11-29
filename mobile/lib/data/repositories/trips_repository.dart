import 'package:dio/dio.dart';

import '../models/trip_models.dart';

class TripsRepository {
  const TripsRepository(this._dio);
  final Dio _dio;

  Future<TripSearchPage> listPublicTrips({
    String? departureWilayaCode,
    String? destinationWilayaCode,
    String? categoryCode,
    String? query,
    String sortBy = 'starts_soon',
    DateTime? startsAfter,
    DateTime? startsBefore,
    int? durationDays,
    String? minPriceDzd,
    String? maxPriceDzd,
    bool availableOnly = false,
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/trips',
      queryParameters: {
        'departure_wilaya_code': ?departureWilayaCode,
        'destination_wilaya_code': ?destinationWilayaCode,
        'category_code': ?categoryCode,
        'query': ?query,
        'sort_by': sortBy,
        'starts_after': ?startsAfter?.toUtc().toIso8601String(),
        'starts_before': ?startsBefore?.toUtc().toIso8601String(),
        'duration_days': ?durationDays,
        'min_price_dzd': ?minPriceDzd,
        'max_price_dzd': ?maxPriceDzd,
        'available_only': availableOnly,
        'limit': limit,
        'offset': offset,
      },
    );
    return TripSearchPage.fromJson(response.data!);
  }

  Future<Trip> getTrip(String tripId) async {
    final response = await _dio.get<Map<String, dynamic>>('/trips/$tripId');
    final payload = response.data!;
    final trip = Map<String, dynamic>.from(
      payload['trip'] as Map<String, dynamic>,
    );
    trip['agency'] = payload['agency'];
    trip['confirmed_seats'] = payload['confirmed_seats'];
    trip['available_seats'] = payload['available_seats'];
    trip['media'] = payload['media'];
    return Trip.fromJson(trip);
  }
}
