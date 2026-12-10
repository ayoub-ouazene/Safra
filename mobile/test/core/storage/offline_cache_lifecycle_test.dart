import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCacheDatabase db;
  late ConnectivityService connection;
  late OfflineAccount? account;
  late List<ConnectivityResult> interfaces;
  late OfflineCacheService cache;
  OfflineCacheService createCache() => OfflineCacheService(
    database: db,
    connection: connection,
    currentAccount: () => account,
    onUpdated: () {},
    onUnauthorized: () {},
  );
  setUp(() {
    db = LocalCacheDatabase(NativeDatabase.memory());
    interfaces = [ConnectivityResult.wifi];
    connection = ConnectivityService(
      initialStatus: SafraConnection.online,
      checkInterfaces: () async => interfaces,
      checkBackend: () async => true,
    );
    account = const OfflineAccount('a', 'traveler');
    cache = createCache();
  });
  tearDown(() async {
    await connection.close();
    await db.close();
  });

  test(
    'known backend outage serves saved data without waiting for a retry',
    () async {
      await cache.readThrough(
        collection: 'trips',
        scopeKey: 'all',
        isPublic: true,
        remote: () async => ['saved'],
      );
      cache = createCache(); // No complete in-memory response after a restart.
      connection.reportRequestFailure();
      final response = Completer<Object?>();
      final started = Completer<void>();
      final value = await cache.readThrough(
        collection: 'trips',
        scopeKey: 'all',
        isPublic: true,
        remote: () {
          started.complete();
          return response.future;
        },
      );
      expect(value, ['saved']);
      await started.future;
      response.complete(['fresh']);
      await cache.synchronizeObserved();
      expect(
        await cache.readThrough(
          collection: 'trips',
          scopeKey: 'all',
          isPublic: true,
          remote: () async => [],
        ),
        ['fresh'],
      );
    },
  );

  test('complete online details stay complete; only the reduced snapshot is persisted', () async {
    var calls = 0;
    Future<Object?> read(OfflineCacheService service) => service.readThrough(
      collection: 'detail',
      scopeKey: 'r1',
      remote: () async {
        calls++;
        return {
          'id': 'r1',
          'answers': ['private answer'],
        };
      },
      sanitize: (value) =>
          Map<String, dynamic>.from(value as Map)..remove('answers'),
    );
    expect((await read(cache) as Map)['answers'], ['private answer']);
    expect((await read(cache) as Map)['answers'], ['private answer']);
    expect(calls, 1);
    // A restart online must fetch full details, not return an editable summary.
    expect((await read(createCache()) as Map)['answers'], ['private answer']);
    expect(calls, 2);
    interfaces = [ConnectivityResult.none];
    await connection.check();
    expect(await read(createCache()), {'id': 'r1'});
    expect(calls, 2);
  });

  test('successful mutation invalidation survives restart and preserves unrelated scopes', () async {
    await cache.readThrough(
      collection: 'reservations',
      scopeKey: 'all',
      remote: () async => ['old'],
    );
    await cache.readThrough(
      collection: 'profile',
      scopeKey: 'me',
      remote: () async => {'name': 'A'},
    );
    await cache.invalidateCollections(['reservations']);
    interfaces = [ConnectivityResult.none];
    await connection.check();
    final restarted = createCache();
    await expectLater(
      restarted.readThrough(
        collection: 'reservations',
        scopeKey: 'all',
        remote: () async => ['wrong'],
      ),
      throwsA(isA<OfflineCacheMiss>()),
    );
    expect(
      await restarted.readThrough(
        collection: 'profile',
        scopeKey: 'me',
        remote: () async => null,
      ),
      {'name': 'A'},
    );
  });

  test('explicit refresh fetches again immediately and retains saved data during an outage', () async {
    await cache.readThrough(
      collection: 'trips',
      scopeKey: 'all',
      isPublic: true,
      remote: () async => ['old'],
    );
    await cache.invalidateCollections(['trips'], discardSaved: false);
    expect(
      await cache.readThrough(
        collection: 'trips',
        scopeKey: 'all',
        isPublic: true,
        remote: () async => ['new'],
      ),
      ['new'],
    );
    await cache.invalidateCollections(['trips'], discardSaved: false);
    expect(
      await cache.readThrough(
        collection: 'trips',
        scopeKey: 'all',
        isPublic: true,
        remote: () => throw const ApiException('Unavailable', 503),
      ),
      ['new'],
    );
  });

  for (final status in [401, 403, 404, 410]) {
    test(
      'HTTP $status removes access to the saved resource instead of falling back',
      () async {
        await cache.readThrough(
          collection: 'announcements',
          scopeKey: 'trip',
          remote: () async => ['private'],
        );
        await cache.invalidateCollections([
          'announcements',
        ], discardSaved: false);
        await expectLater(
          cache.readThrough(
            collection: 'announcements',
            scopeKey: 'trip',
            remote: () => throw ApiException('Denied', status),
          ),
          throwsA(isA<ApiException>()),
        );
        interfaces = [ConnectivityResult.none];
        await connection.check();
        await expectLater(
          cache.readThrough(
            collection: 'announcements',
            scopeKey: 'trip',
            remote: () async => null,
          ),
          throwsA(isA<OfflineCacheMiss>()),
        );
      },
    );
  }

  test(
    'logout and login to the same account cannot revive an earlier request',
    () async {
      final response = Completer<Object?>();
      final started = Completer<void>();
      final rejected = expectLater(
        cache.readThrough(
          collection: 'profile',
          scopeKey: 'me',
          remote: () {
            started.complete();
            return response.future;
          },
        ),
        throwsA(isA<ApiException>()),
      );
      await started.future;
      await cache.clearAccount('a');
      response.complete({'name': 'old session'});
      await rejected;
      interfaces = [ConnectivityResult.none];
      await connection.check();
      await expectLater(
        cache.readThrough(
          collection: 'profile',
          scopeKey: 'me',
          remote: () async => null,
        ),
        throwsA(isA<OfflineCacheMiss>()),
      );
    },
  );

  test('reconnect fetches previously observed uncached screens', () async {
    interfaces = [ConnectivityResult.none];
    await connection.check();
    var calls = 0;
    Future<Object?> read() => cache.readThrough(
      collection: 'notifications',
      scopeKey: 'all',
      remote: () async {
        calls++;
        return [];
      },
    );
    await expectLater(read(), throwsA(isA<OfflineCacheMiss>()));
    expect(calls, 0);
    interfaces = [ConnectivityResult.wifi];
    await connection.check();
    expect(await cache.synchronizeObserved(), 1);
    expect(await read(), isEmpty);
    expect(calls, 1);
  });
}
