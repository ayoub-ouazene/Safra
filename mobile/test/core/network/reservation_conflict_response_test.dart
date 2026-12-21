import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/repositories/reservations_repository.dart';

void main() {
  for (final (code, kind) in [
    ('ACTIVE_RESERVATION_EXISTS', ReservationConflictKind.active),
    ('IDEMPOTENCY_KEY_CONFLICT', ReservationConflictKind.keyReused),
    ('RESERVATION_STATE_CONFLICT', ReservationConflictKind.stateChanged),
  ]) {
    test('decodes HTTP 409 $code without retrying', () async {
      var requests = 0;
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:1/api/v1'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests++;
            expect(request.path, '/trips/trip/reservations');
            expect((request.data as Map)['idempotency_key'], 'supplied-key');
            final response = Response<dynamic>(
              requestOptions: request,
              statusCode: 409,
              data: {
                'error': {
                  'code': code,
                  'details': kind == ReservationConflictKind.active
                      ? {
                          'reservation_id': 'existing-id',
                          'status': 'waitlisted',
                        }
                      : <String, Object>{},
                },
              },
            );
            handler.reject(
              DioException.badResponse(
                statusCode: 409,
                requestOptions: request,
                response: response,
              ),
            );
          },
        ),
      );
      await expectLater(
        ReservationsRepository(dio).submit(
          tripId: 'trip',
          formVersionId: 'current-form',
          participants: const [
            {'full_name': 'Amel'},
          ],
          idempotencyKey: 'supplied-key',
        ),
        throwsA(
          isA<ReservationSubmissionConflict>()
              .having((error) => error.kind, 'kind', kind)
              .having(
                (error) => error.reservationId,
                'id',
                kind == ReservationConflictKind.active ? 'existing-id' : null,
              )
              .having(
                (error) => error.status,
                'status',
                kind == ReservationConflictKind.active ? 'waitlisted' : null,
              ),
        ),
      );
      expect(requests, 1);
    });
  }

  test(
    'other HTTP 409 errors still reach the original Dio error path',
    () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:1/api/v1'));
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            handler.reject(
              DioException.badResponse(
                statusCode: 409,
                requestOptions: request,
                response: Response<dynamic>(
                  requestOptions: request,
                  statusCode: 409,
                  data: const {
                    'error': {'code': 'FORM_VERSION_INVALID'},
                  },
                ),
              ),
            );
          },
        ),
      );
      await expectLater(
        ReservationsRepository(dio).submit(
          tripId: 'trip',
          formVersionId: 'old-form',
          participants: const [
            {'full_name': 'Amel'},
          ],
        ),
        throwsA(isA<DioException>()),
      );
    },
  );
}
