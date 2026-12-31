import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/api_providers.dart';
import '../models/trip_coordinates.dart';

final geocodingRepositoryProvider = Provider(
  (ref) => GeocodingRepository(ref.watch(dioProvider)),
);

class MapPlace {
  const MapPlace(
    this.point,
    this.label, {
    this.city = '',
    this.wilayaCode,
    this.zoom = 16,
    this.fromGeoapify = false,
  });
  final TripCoordinates point;
  final String label;
  final String city;
  final String? wilayaCode;
  final double zoom;
  final bool fromGeoapify;

  factory MapPlace.fromJson(Map<String, dynamic> data) {
    final point = readTripCoordinates({
      'place_latitude': data['latitude'],
      'place_longitude': data['longitude'],
    }, 'place');
    if (point == null) throw const FormatException('Invalid place');
    return MapPlace(
      point,
      data['label'] as String,
      city: data['city'] as String? ?? '',
      wilayaCode: data['wilaya_code'] as String?,
      fromGeoapify: data['provider'] == 'geoapify',
      zoom: (data['zoom'] as num).toDouble().clamp(2, 19),
    );
  }
}

class GeocodingRepository {
  const GeocodingRepository(this.dio);
  final Dio dio;

  Future<List<MapPlace>> search(String query, String language) async {
    final response = await dio.post<List<dynamic>>(
      '/locations/search',
      data: {'query': query, 'language': language},
    );
    return [
      for (final row in response.data!)
        MapPlace.fromJson(row as Map<String, dynamic>),
    ];
  }

  Future<MapPlace?> reverse(TripCoordinates point, String language) async {
    final response = await dio.post<Map<String, dynamic>>(
      '/locations/reverse',
      data: {
        'latitude': point.latitude,
        'longitude': point.longitude,
        'language': language,
      },
    );
    final data = response.data;
    return data == null ? null : MapPlace.fromJson(data);
  }
}
