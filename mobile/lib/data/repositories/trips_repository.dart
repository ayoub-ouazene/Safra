import 'package:dio/dio.dart';

import '../models/trip_models.dart';

class TripsRepository {
  const TripsRepository(this._dio);

  final Dio _dio;

  Future<List<TripSearchResult>> listPublicTrips({
    String? departureWilayaCode,
    String? destinationWilayaCode,
    String? categoryCode,
    int? durationDays,
    String? minPriceDzd,
    String? maxPriceDzd,
    bool availableOnly = false,
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await _dio.get<List<dynamic>>(
      '/trips',
      queryParameters: {
        'departure_wilaya_code': ?departureWilayaCode,
        'destination_wilaya_code': ?destinationWilayaCode,
        'category_code': ?categoryCode,
        'duration_days': ?durationDays,
        'min_price_dzd': ?minPriceDzd,
        'max_price_dzd': ?maxPriceDzd,
        'available_only': availableOnly,
        'limit': limit,
        'offset': offset,
      },
    );
    return response.data!
        .map((item) => TripSearchResult.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<Trip> getTrip(String tripId) async {
    final response = await _dio.get<Map<String, dynamic>>('/trips/$tripId');
    return Trip.fromJson(response.data!['trip'] as Map<String, dynamic>);
  }
}
