import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'expired snapshots are not served during a long offline period',
    () async {
      final db = LocalCacheDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.replaceScope(
        environment: 'local',
        accountId: 'a',
        role: 'traveler',
        collection: 'trips',
        scopeKey: 'all',
        items: [
          {'id': 'old'},
        ],
        itemId: (item) => item['id'] as String,
        syncedAt: DateTime.now().toUtc().subtract(const Duration(days: 31)),
      );
      final result = await db.readScope(
        environment: 'local',
        accountId: 'a',
        role: 'traveler',
        collection: 'trips',
        scopeKey: 'all',
      );
      expect(result.hasCache, isFalse);
    },
  );

  test('scoped writes are transactional, replace duplicates, and preserve empty responses', () async {
    final db = LocalCacheDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    Future<CacheRead> read(String account, String environment) => db.readScope(
      environment: environment,
      accountId: account,
      role: 'traveler',
      collection: 'reservations',
      scopeKey: 'all',
    );
    expect((await read('a', 'local')).hasCache, isFalse);
    await db.replaceScope(
      environment: 'local',
      accountId: 'a',
      role: 'traveler',
      collection: 'reservations',
      scopeKey: 'all',
      items: [
        {'id': 'r1', 'status': 'pending'},
      ],
      itemId: (item) => item['id'] as String,
      syncedAt: DateTime.utc(2026, 12, 6),
    );
    expect((await read('a', 'local')).items.single['status'], 'pending');
    expect(
      (await read('a', 'local')).syncedAt!.toUtc(),
      DateTime.utc(2026, 12, 6),
    );
    expect((await read('b', 'local')).hasCache, isFalse);
    expect((await read('a', 'production')).hasCache, isFalse);

    await expectLater(
      db.replaceScope(
        environment: 'local',
        accountId: 'a',
        role: 'traveler',
        collection: 'reservations',
        scopeKey: 'all',
        items: [
          {'id': 'same'},
          {'id': 'same'},
        ],
        itemId: (item) => item['id'] as String,
      ),
      throwsFormatException,
    );
    expect((await read('a', 'local')).items.single['id'], 'r1');

    await db.replaceScope(
      environment: 'local',
      accountId: 'a',
      role: 'traveler',
      collection: 'reservations',
      scopeKey: 'all',
      items: [],
      itemId: (item) => item['id'] as String,
    );
    expect((await read('a', 'local')).hasCache, isTrue);
    expect((await read('a', 'local')).items, isEmpty);
    await db.clearAccount('a');
    expect((await read('a', 'local')).hasCache, isFalse);
  });

  test('cache survives database recreation and version-one migration', () async {
    final directory = await Directory.systemTemp.createTemp('safra-db-test-');
    addTearDown(() async => directory.delete(recursive: true));
    final file = File('${directory.path}${Platform.pathSeparator}cache.sqlite');
    final legacy = sqlite3.open(file.path);
    legacy.execute(
      'CREATE TABLE cache_scopes ('
      'id TEXT NOT NULL PRIMARY KEY, environment TEXT NOT NULL, '
      'account_id TEXT NOT NULL, role TEXT NOT NULL, collection TEXT NOT NULL, '
      'scope_key TEXT NOT NULL, synced_at INTEGER NOT NULL, item_count INTEGER NOT NULL)',
    );
    legacy.execute(
      'CREATE TABLE cached_snapshots ('
      'scope_id TEXT NOT NULL, item_id TEXT NOT NULL, sort_order INTEGER NOT NULL, '
      'payload_json TEXT NOT NULL, PRIMARY KEY (scope_id, item_id), '
      'FOREIGN KEY (scope_id) REFERENCES cache_scopes (id) ON DELETE CASCADE)',
    );
    legacy.execute('PRAGMA user_version = 1');
    legacy.close();

    var db = LocalCacheDatabase(NativeDatabase(file));
    await db.replaceScope(
      environment: 'local',
      accountId: 'a',
      role: 'agency',
      collection: 'trips',
      scopeKey: 'all',
      items: [
        {'id': 't1'},
      ],
      itemId: (item) => item['id'] as String,
    );
    await db.close();
    db = LocalCacheDatabase(NativeDatabase(file));
    final cached = await db.readScope(
      environment: 'local',
      accountId: 'a',
      role: 'agency',
      collection: 'trips',
      scopeKey: 'all',
    );
    expect(cached.items.single['id'], 't1');
    await db.close();
  });
}
