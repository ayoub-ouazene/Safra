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

  test(
    'a fresh launch can read live data when SQLite cannot save it',
    () async {
      final db = LocalCacheDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get();
      await db.customStatement('PRAGMA query_only = ON');
      final connection = ConnectivityService();
      addTearDown(connection.dispose);
      final service = OfflineCacheService(
        database: db,
        connection: connection,
        currentAccount: () => const OfflineAccount('a', 'traveler'),
        onUpdated: () => fail('No snapshot was saved'),
        onUnauthorized: () {},
      );
      expect(
        await service.readThrough(
          collection: 'profile',
          scopeKey: 'me',
          remote: () async => {'name': 'Traveler'},
        ),
        {'name': 'Traveler'},
      );
    },
  );

  test('remote responses persist, offline reads survive recreation, and accounts isolate', () async {
    final db = LocalCacheDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var interfaces = <ConnectivityResult>[ConnectivityResult.wifi];
    final connection = ConnectivityService(
      initialStatus: SafraConnection.online,
      checkInterfaces: () async => interfaces,
      interfaceChanges: const Stream.empty(),
      checkBackend: () async => true,
    );
    addTearDown(connection.dispose);
    OfflineAccount? account = const OfflineAccount('traveler-a', 'traveler');
    var updates = 0;
    OfflineCacheService service() => OfflineCacheService(
      database: db,
      connection: connection,
      currentAccount: () => account,
      onUpdated: () => updates++,
      onUnauthorized: () {},
    );
    final first = service();
    var calls = 0;
    Future<Object?> remote() async {
      calls++;
      return [
        {'id': 'r1', 'status': 'pending'},
      ];
    }

    final online = await first.readThrough(
      collection: 'reservations',
      scopeKey: 'all',
      remote: remote,
    ) as List;
    expect(online.single['id'], 'r1');
    expect(calls, 1);
    expect(updates, 1);
    interfaces = [ConnectivityResult.none];
    await connection.check();
    final offline = await service().readThrough(
      collection: 'reservations',
      scopeKey: 'all',
      remote: () => throw StateError('Network should not be requested'),
    ) as List;
    expect(offline.single['status'], 'pending');
    expect(calls, 1);
      await expectLater(
      first.lastSynced(collection: 'reservations', scopeKey: 'all'),
      completion(isNotNull),
    );
    account = const OfflineAccount('traveler-b', 'traveler');
    await expectLater(
      first.readThrough(
        collection: 'reservations',
        scopeKey: 'all',
        remote: remote,
      ),
      throwsA(isA<OfflineCacheMiss>()),
    );
    expect(() => first.guardMutation(), throwsA(isA<ApiException>()));
  });

  test(
    'failed refresh keeps cache and authorization failure removes it',
    () async {
      final db = LocalCacheDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final connection = ConnectivityService(
        initialStatus: SafraConnection.online,
      );
      addTearDown(connection.dispose);
      final service = OfflineCacheService(
        database: db,
        connection: connection,
        currentAccount: () => const OfflineAccount('a', 'agency'),
        onUpdated: () {},
        onUnauthorized: () {},
      );
      await service.readThrough(
        collection: 'requests',
        scopeKey: 'all',
        remote: () async => <Object?>[
          {'id': 'r1'},
        ],
      );
      final before = await service.lastSynced(
        collection: 'requests',
        scopeKey: 'all',
      );
      await service.invalidateCollections(['requests'], discardSaved: false);
      final cached = await service.readThrough(
        collection: 'requests',
        scopeKey: 'all',
        remote: () => throw StateError('temporary failure'),
      ) as List;
      expect(cached.single['id'], 'r1');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(
        await service.lastSynced(collection: 'requests', scopeKey: 'all'),
        before,
      );

      // Reconnection explicitly refreshes observed scopes despite the short retry limit.
      connection.reportRequestSuccess();
      await expectLater(
        service.readThrough(
          collection: 'requests',
          scopeKey: 'all',
          remote: () => throw const ApiException('Denied', 403),
        ),
        throwsA(isA<ApiException>()),
      );
      await service.synchronizeObserved();
      expect(
        await service.lastSynced(collection: 'requests', scopeKey: 'all'),
        isNull,
      );
    },
  );

  test(
    'logout during a fetch cannot write the previous account cache',
    () async {
      final db = LocalCacheDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final connection = ConnectivityService(
        initialStatus: SafraConnection.online,
      );
      addTearDown(connection.dispose);
      OfflineAccount? account = const OfflineAccount('a', 'traveler');
      final pending = Completer<Object?>();
      final service = OfflineCacheService(
        database: db,
        connection: connection,
        currentAccount: () => account,
        onUpdated: () {},
        onUnauthorized: () {},
      );
      final request = expectLater(
        service.readThrough(
          collection: 'profile',
          scopeKey: 'me',
          remote: () => pending.future,
        ),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
      account = null;
      pending.complete({'name': 'Old user'});
      await request;
      final previous = await db.readScope(
        environment: 'https://safra-woad.vercel.app/api/v1',
        accountId: 'a',
        role: 'traveler',
        collection: 'profile',
        scopeKey: 'me',
      );
      expect(previous.hasCache, isFalse);
    },
  );

  test('a pre-mutation read cannot overwrite a newer refresh', () async {
    final db = LocalCacheDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final connection = ConnectivityService(
      initialStatus: SafraConnection.online,
    );
    addTearDown(connection.dispose);
    final service = OfflineCacheService(
      database: db,
      connection: connection,
      currentAccount: () => const OfflineAccount('a', 'traveler'),
      onUpdated: () {},
      onUnauthorized: () {},
    );
    await service.readThrough(
      collection: 'reservations',
      scopeKey: 'all',
      remote: () async => {'status': 'old'},
    );
    final oldResponse = Completer<Object?>();
    await service.invalidateCollections(['reservations']);
    final pendingRead = expectLater(
      service.readThrough(
        collection: 'reservations',
        scopeKey: 'all',
        remote: () => oldResponse.future,
      ),
      throwsA(isA<ApiException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await service.invalidateCollections(['reservations']);
    await service.readThrough(
      collection: 'reservations',
      scopeKey: 'all',
      remote: () async => {'status': 'new'},
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    oldResponse.complete({'status': 'old'});
    await pendingRead;
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final cache = await db.readScope(
      environment: 'https://safra-woad.vercel.app/api/v1',
      accountId: 'a',
      role: 'traveler',
      collection: 'reservations',
      scopeKey: 'all',
    );
    expect((cache.items.single['value'] as Map)['status'], 'new');
  });

  test('invalid remote payload does not replace a valid snapshot', () async {
    final db = LocalCacheDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final connection = ConnectivityService(
      initialStatus: SafraConnection.online,
    );
    addTearDown(connection.dispose);
    final service = OfflineCacheService(
      database: db,
      connection: connection,
      currentAccount: () => const OfflineAccount('a', 'traveler'),
      onUpdated: () {},
      onUnauthorized: () {},
    );
    void validate(Object? value) {
      if ((value as Map)['status'] != 'valid') throw const FormatException();
    }

    await service.readThrough(
      collection: 'profile',
      scopeKey: 'me',
      remote: () async => {'status': 'valid'},
      validate: validate,
    );
    await service.invalidateCollections(['profile'], discardSaved: false);
    final cached = await service.readThrough(
      collection: 'profile',
      scopeKey: 'me',
      remote: () async => {'status': 'broken'},
      validate: validate,
    ) as Map;
    expect(cached['status'], 'valid');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    final persisted = await db.readScope(
      environment: 'https://safra-woad.vercel.app/api/v1',
      accountId: 'a',
      role: 'traveler',
      collection: 'profile',
      scopeKey: 'me',
    );
    expect((persisted.items.single['value'] as Map)['status'], 'valid');
  });
}
