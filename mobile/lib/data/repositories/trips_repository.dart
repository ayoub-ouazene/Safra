import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/trip_coordinates.dart';

import 'package:dio/dio.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/trip_models.dart';
import '../cache_snapshot_validation.dart';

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
    TripCoordinates? reference,
    DateTime? startsAfter,
    DateTime? startsBefore,
    bool futureOnly = false,
    int? durationDays,
    String? minPriceDzd,
    String? maxPriceDzd,
    bool availableOnly = false,
    bool excludeJoined = false,
    int limit = 20,
    int offset = 0,
  }) async {
    final cutoff = futureOnly ? DateTime.now().toUtc() : startsAfter?.toUtc();
    final parameters = <String, dynamic>{
      'departure_wilaya_code': ?departureWilayaCode,
      'destination_wilaya_code': ?destinationWilayaCode,
      'category_code': ?categoryCode,
      'query': ?query,
      'sort_by': sortBy,
      'starts_after': ?cutoff?.toIso8601String(),
      'starts_before': ?startsBefore?.toUtc().toIso8601String(),
      'duration_days': ?durationDays,
      'min_price_dzd': ?minPriceDzd,
      'max_price_dzd': ?maxPriceDzd,
      'available_only': availableOnly,
      if (excludeJoined) 'exclude_joined': true,
      'limit': limit,
      'offset': offset,
    };
    final nearby = sortBy == 'nearest';
    if (nearby &&
        (reference == null ||
            readTripCoordinates(
                  tripCoordinateFields('reference', reference),
                  'reference',
                ) ==
                null)) {
      throw ArgumentError('A valid reference point is required');
    }
    Future<dynamic> remote() async {
      if (!nearby) {
        return (await _dio.get<Map<String, dynamic>>(
          '/trips',
          queryParameters: parameters,
        )).data!;
      }
      final body = Map.of(parameters)
        ..remove('exclude_joined')
        ..remove('sort_by');
      return (await _dio.post<Map<String, dynamic>>(
        '/trips/nearby',
        data: {...body, ...tripCoordinateFields('reference', reference)},
        queryParameters: {if (excludeJoined) 'exclude_joined': true},
      )).data!;
    }

    // The cutoff changes every request; keep the cache scope stable so saved
    // Explore results remain available offline. Callers filter saved rows again.
    final cacheParameters = Map<String, dynamic>.from(parameters);
    if (futureOnly) cacheParameters['starts_after'] = null;
    if (nearby) {
      // Persist only an opaque scope identifier. The selected point lives in the page.
      cacheParameters['reference'] = sha256
          .convert(
            utf8.encode(jsonEncode([reference!.latitude, reference.longitude])),
          )
          .toString();
    }
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'public_trips',
            scopeKey: Uri(
              queryParameters: cacheParameters.map(
                (key, value) => MapEntry(key, value.toString()),
              ),
            ).query,
            isPublic: !excludeJoined,
            observeForReconnect: !nearby,
            remote: remote,
            validate: (value) =>
                TripSearchPage.fromJson(value as Map<String, dynamic>),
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
            validate: (value) =>
                validateCacheSnapshot('public_trip_detail', value),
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
