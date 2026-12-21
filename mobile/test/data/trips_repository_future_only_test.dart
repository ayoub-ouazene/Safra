import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/repositories/trips_repository.dart';

void main() {
  test(
    'future-only Explore requests send a current departure cutoff',
    () async {
      late Map<String, dynamic> sent;
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            sent = options.queryParameters;
            handler.resolve(
              Response(
                requestOptions: options,
                data: {
                  'items': <Object>[],
                  'total': 0,
                  'limit': 20,
                  'offset': 0,
                  'has_more': false,
                },
              ),
            );
          },
        ),
      );

      final before = DateTime.now().toUtc();
      await TripsRepository(dio).listPublicTrips(futureOnly: true);
      final after = DateTime.now().toUtc();
      final cutoff = DateTime.parse(sent['starts_after'] as String);
      expect(cutoff.isBefore(before), isFalse);
      expect(cutoff.isAfter(after), isFalse);

      await TripsRepository(dio).listPublicTrips();
      expect(sent.containsKey('starts_after'), isFalse);
      dio.close();
    },
  );
}
