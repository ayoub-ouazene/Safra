import 'package:dio/dio.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/reservation_models.dart';

class ReservationsRepository {
  const ReservationsRepository(this._dio, {this.cache});

  final Dio _dio;
  final OfflineCacheService? cache;

  Future<List<ReservationListItem>> listMine({String? status}) async {
    Future<dynamic> remote() async => (await _dio.get<List<dynamic>>(
      '/me/reservations',
      queryParameters: {'reservation_status': ?status},
    )).data!;
    final List<dynamic> payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'traveler_reservations',
            scopeKey: status ?? 'all',
            remote: remote,
            validate: (value) {
              for (final item in value as List) {
                ReservationListItem.fromJson(item as Map<String, dynamic>);
              }
            },
          ) as List<dynamic>;
    return payload
        .map(
          (item) => ReservationListItem.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  Future<ReservationDetails> getDetails(String reservationId) async {
    Future<dynamic> remote() async =>
        (await _dio.get<Map<String, dynamic>>('/reservations/$reservationId'))
            .data!;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'traveler_reservation_detail',
            scopeKey: reservationId,
            remote: remote,
            validate: (value) =>
                ReservationDetails.fromJson(value as Map<String, dynamic>),
            sanitize: (value) => Map<String, dynamic>.from(value as Map)
              ..remove('answers')
              ..remove('participants'),
          ) as Map<String, dynamic>;
    return ReservationDetails.fromJson(payload);
  }

  Future<ReservationDetails> submit({
    required String tripId,
    required String formVersionId,
    required List<Map<String, dynamic>> participants,
    List<Map<String, dynamic>> bookingAnswers = const [],
    List<Map<String, dynamic>> participantAnswers = const [],
    String? idempotencyKey,
  }) async {
    cache?.guardMutation();
    final response = await _dio.post<Map<String, dynamic>>(
      '/trips/$tripId/reservations',
      data: {
        'form_version_id': formVersionId,
        'participants': participants,
        'booking_answers': bookingAnswers,
        'participant_answers': participantAnswers,
        'idempotency_key': ?idempotencyKey,
      },
    );
    await cache?.invalidateCollections([
      'traveler_reservations',
      'traveler_reservation_detail',
      'public_trip_detail',
      'public_trips',
      'traveler_announcements',
    ]);
    return ReservationDetails.fromJson(response.data!);
  }

  Future<ReservationDetails> edit({
    required String reservationId,
    required String formVersionId,
    required List<Map<String, dynamic>> participants,
    required List<Map<String, dynamic>> bookingAnswers,
    required List<Map<String, dynamic>> participantAnswers,
  }) async {
    cache?.guardMutation();
    final response = await _dio.patch<Map<String, dynamic>>(
      '/reservations/$reservationId',
      data: {
        'form_version_id': formVersionId,
        'participants': participants,
        'booking_answers': bookingAnswers,
        'participant_answers': participantAnswers,
      },
    );
    await cache?.invalidateCollections([
      'traveler_reservations',
      'traveler_reservation_detail',
    ]);
    return ReservationDetails.fromJson(response.data!);
  }

  Future<ReservationDetails> withdraw(
    String reservationId, {
    String? reason,
  }) async {
    cache?.guardMutation();
    final response = await _dio.post<Map<String, dynamic>>(
      '/reservations/$reservationId/withdraw',
      data: {'reason': ?reason},
    );
    await cache?.invalidateCollections([
      'traveler_reservations',
      'traveler_reservation_detail',
      'public_trip_detail',
      'public_trips',
      'traveler_announcements',
    ]);
    return ReservationDetails.fromJson(response.data!);
  }
}
