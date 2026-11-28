import 'package:dio/dio.dart';

import '../models/reservation_models.dart';

class ReservationsRepository {
  const ReservationsRepository(this._dio);

  final Dio _dio;

  Future<List<ReservationListItem>> listMine({String? status}) async {
    final response = await _dio.get<List<dynamic>>(
      '/me/reservations',
      queryParameters: {'reservation_status': ?status},
    );
    return response.data!
        .map(
          (item) => ReservationListItem.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  Future<ReservationDetails> getDetails(String reservationId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/reservations/$reservationId',
    );
    return ReservationDetails.fromJson(response.data!);
  }

  Future<ReservationDetails> submit({
    required String tripId,
    required String formVersionId,
    required List<Map<String, dynamic>> participants,
    List<Map<String, dynamic>> bookingAnswers = const [],
    List<Map<String, dynamic>> participantAnswers = const [],
    String? idempotencyKey,
  }) async {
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
    return ReservationDetails.fromJson(response.data!);
  }

  Future<ReservationDetails> edit({
    required String reservationId,
    required String formVersionId,
    required List<Map<String, dynamic>> participants,
    required List<Map<String, dynamic>> bookingAnswers,
    required List<Map<String, dynamic>> participantAnswers,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/reservations/$reservationId',
      data: {
        'form_version_id': formVersionId,
        'participants': participants,
        'booking_answers': bookingAnswers,
        'participant_answers': participantAnswers,
      },
    );
    return ReservationDetails.fromJson(response.data!);
  }

  Future<ReservationDetails> withdraw(
    String reservationId, {
    String? reason,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/reservations/$reservationId/withdraw',
      data: {'reason': ?reason},
    );
    return ReservationDetails.fromJson(response.data!);
  }
}
