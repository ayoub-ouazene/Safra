import 'package:dio/dio.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/reservation_models.dart';
import '../models/trip_history_models.dart';
import '../cache_snapshot_validation.dart';

enum ReservationConflictKind { active, keyReused, stateChanged }

class ReservationSubmissionConflict implements Exception {
  const ReservationSubmissionConflict(
    this.kind, {
    this.reservationId,
    this.status,
  });

  final ReservationConflictKind kind;
  final String? reservationId;
  final String? status;

  static ReservationSubmissionConflict? _fromResponse(
    Response<dynamic>? response,
  ) {
    final data = response?.data;
    if (response?.statusCode != 409 || data is! Map) return null;
    final error = data['error'];
    if (error is! Map) return null;
    final details = error['details'];
    final id = details is Map ? details['reservation_id'] : null;
    final status = details is Map ? details['status'] : null;
    return switch (error['code']) {
      'ACTIVE_RESERVATION_EXISTS' => ReservationSubmissionConflict(
        ReservationConflictKind.active,
        reservationId: id is String && id.trim().isNotEmpty ? id.trim() : null,
        status: status is String && activeReservationStatuses.contains(status)
            ? status
            : null,
      ),
      'IDEMPOTENCY_KEY_CONFLICT' => const ReservationSubmissionConflict(
        ReservationConflictKind.keyReused,
      ),
      'RESERVATION_STATE_CONFLICT' => const ReservationSubmissionConflict(
        ReservationConflictKind.stateChanged,
      ),
      _ => null,
    };
  }
}

class ReservationsRepository {
  const ReservationsRepository(this._dio, {this.cache});

  final Dio _dio;
  final OfflineCacheService? cache;

  Future<TripHistoryPage> listTripHistory({int offset = 0}) async {
    Future<dynamic> remote() async => (await _dio.get<Map<String, dynamic>>(
      '/me/trip-history',
      queryParameters: {'offset': offset, 'limit': 20},
    )).data!;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'traveler_trip_history',
            scopeKey: offset.toString(),
            remote: remote,
            validate: (value) =>
                validateCacheSnapshot('traveler_trip_history', value),
          );
    return TripHistoryPage.fromJson(payload as Map<String, dynamic>);
  }

  Future<ReservationPasses> getPasses(String reservationId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/reservations/$reservationId/passes',
    );
    return ReservationPasses.fromJson(response.data!);
  }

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
            validate: (value) =>
                validateCacheSnapshot('traveler_reservations', value),
          ) as List<dynamic>;
    return payload
        .map(
          (item) => ReservationListItem.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> _fetchDetailsPayload(
    String reservationId,
  ) async =>
      (await _dio.get<Map<String, dynamic>>('/reservations/$reservationId'))
          .data!;

  Future<ReservationDetails> fetchLiveDetails(String reservationId) async =>
      ReservationDetails.fromJson(await _fetchDetailsPayload(reservationId));

  Future<ReservationDetails> getDetails(String reservationId) async {
    final payload = cache == null
        ? await _fetchDetailsPayload(reservationId)
        : await cache!.readThrough(
            collection: 'traveler_reservation_detail',
            scopeKey: reservationId,
            remote: () => _fetchDetailsPayload(reservationId),
            validate: (value) =>
                validateCacheSnapshot('traveler_reservation_detail', value),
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
    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.post<Map<String, dynamic>>(
        '/trips/$tripId/reservations',
        data: {
          'form_version_id': formVersionId,
          'participants': participants,
          'booking_answers': bookingAnswers,
          'participant_answers': participantAnswers,
          'idempotency_key': ?idempotencyKey,
        },
      );
    } on DioException catch (error) {
      final conflict = ReservationSubmissionConflict._fromResponse(
        error.response,
      );
      if (conflict == null) rethrow;
      await cache?.invalidateCollections([
        'traveler_reservations',
        'traveler_reservation_detail',
        'public_trip_detail',
        'public_trips',
      ], discardSaved: false);
      throw conflict;
    }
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
