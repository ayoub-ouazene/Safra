import 'package:dio/dio.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/trip_models.dart';

class TripsRepository {
  const TripsRepository(this._dio, {this.cache});
  final Dio _dio;
  final OfflineCacheService? cache;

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
    final parameters = <String, dynamic>{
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
    };
    Future<dynamic> remote() async => (await _dio.get<Map<String, dynamic>>(
      '/trips',
      queryParameters: parameters,
    )).data!;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'public_trips',
            scopeKey: Uri(
              queryParameters: parameters.map(
                (key, value) => MapEntry(key, value.toString()),
              ),
            ).query,
            isPublic: true,
            remote: remote,
            validate: (value) => TripSearchPage.fromJson(value as Map<String, dynamic>),
          ) as Map<String, dynamic>;
    return TripSearchPage.fromJson(payload);
  }

  Future<Trip> getTrip(String tripId) async {
    Future<dynamic> remote() async =>
        (await _dio.get<Map<String, dynamic>>('/trips/$tripId')).data!;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'public_trip_detail',
            scopeKey: tripId,
            isPublic: true,
            remote: remote,
            validate: (value) {
              final payload = value as Map<String, dynamic>;
              final trip = Map<String, dynamic>.from(payload['trip'] as Map);
              trip['agency'] = payload['agency'];
              trip['confirmed_seats'] = payload['confirmed_seats'];
              trip['available_seats'] = payload['available_seats'];
              trip['media'] = payload['media'];
              Trip.fromJson(trip);
            },
          ) as Map<String, dynamic>;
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
