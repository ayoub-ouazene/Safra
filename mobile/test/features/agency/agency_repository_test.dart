import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/agency/agency_repository.dart';

class RecordingApiClient extends ApiClient {
  RecordingApiClient(this.responses);

  final Map<String, dynamic> responses;
  String? lastPath;
  Object? lastData;

  @override
  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    lastPath = path;
    return Response<dynamic>(
      requestOptions: RequestOptions(path: path),
      data: responses[path],
      statusCode: 200,
    );
  }

  @override
  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    lastPath = path;
    lastData = data;
    return Response<dynamic>(
      requestOptions: RequestOptions(path: path),
      data: responses[path],
      statusCode: 200,
    );
  }
}

void main() {
  test('fetches reservations with the contract status filter', () async {
    final client = RecordingApiClient({
      '/agency/trips/trip-1/reservations': <Map<String, dynamic>>[],
    });
    final repository = AgencyRepository(client);

    await repository.fetchReservations('trip-1', status: 'pending_review');

    expect(client.lastPath, '/agency/trips/trip-1/reservations');
  });

  test('posts reservation decisions and maps the detail response', () async {
    final client = RecordingApiClient({
      '/agency/reservations/reservation-1/decision': {
        'id': 'reservation-1',
        'reference_code': 'SFR-0001',
        'status': 'confirmed',
        'seat_count': 1,
        'submitted_at': '2026-11-26T10:00:00Z',
        'trip': {
          'id': 'trip-1',
          'title': 'Trip',
          'destination_wilaya_code': '01',
          'destination_city': 'Adrar',
          'starts_at': '2026-12-01T08:00:00Z',
          'ends_at': '2026-12-02T18:00:00Z',
        },
        'participants': <dynamic>[],
        'status_history': <dynamic>[],
        'next_action': 'Done',
      },
    });
    final repository = AgencyRepository(client);

    final result = await repository.decideReservation(
      'reservation-1',
      'confirm',
    );

    expect(client.lastPath, '/agency/reservations/reservation-1/decision');
    expect((client.lastData! as Map<String, dynamic>)['decision'], 'confirm');
    expect(result.status, 'confirmed');
    expect(result.tripId, 'trip-1');
  });
}
