import 'package:drift/native.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/repositories/trips_repository.dart';

void main() {
  test(
    'nearby pages are scoped to the point, filters and page while offline',
    () async {
      final database = LocalCacheDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final dio = Dio();
      addTearDown(dio.close);
      final requests = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            requests.add(r);
            h.resolve(
              Response(
                requestOptions: r,
                data: {
                  'items': [],
                  'total': 12,
                  'offset': 0,
                  'has_more': true,
                  'limit': 5,
                },
              ),
            );
          },
        ),
      );
      TripsRepository repository(SafraConnection status) {
        final connection = ConnectivityService(initialStatus: status);
        addTearDown(connection.dispose);
        final cache = OfflineCacheService(
          database: database,
          connection: connection,
          currentAccount: () => null,
          onUpdated: () {},
          onUnauthorized: () {},
        );
        addTearDown(cache.dispose);
        return TripsRepository(dio, cache: cache);
      }

      const point = (latitude: 35.370123, longitude: 1.32);
      final online = repository(SafraConnection.online);
      await online.listPublicTrips(
        reference: point,
        sortBy: 'nearest',
        query: 'hike',
        limit: 5,
        futureOnly: true,
      );
      expect(requests.single.path, '/trips/nearby');
      expect(requests.single.uri.query, isEmpty);
      expect(requests.single.data['reference_latitude'], point.latitude);
      final offline = repository(SafraConnection.offline);
      final page = await offline.listPublicTrips(
        reference: point,
        sortBy: 'nearest',
        query: 'hike',
        limit: 5,
        futureOnly: true,
      );
      expect(page.hasMore, isTrue);
      for (final (reference, query, offset) in [
        (point, 'walk', 0),
        (point, 'hike', 5),
        ((latitude: 35.370124, longitude: 1.32), 'hike', 0),
      ]) {
        await expectLater(
          offline.listPublicTrips(
            reference: reference,
            sortBy: 'nearest',
            query: query,
            limit: 5,
            offset: offset,
            futureOnly: true,
          ),
          throwsA(isA<OfflineCacheMiss>()),
        );
      }
      await expectLater(
        online.listPublicTrips(
          reference: (latitude: double.nan, longitude: 0),
          sortBy: 'nearest',
        ),
        throwsArgumentError,
      );
      expect(requests.length, 1);
    },
  );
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
