import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

part 'local_cache_database.g.dart';

class CacheScopes extends Table {
  TextColumn get id => text()();
  TextColumn get environment => text()();
  TextColumn get accountId => text()();
  TextColumn get role => text()();
  TextColumn get collection => text()();
  TextColumn get scopeKey => text()();
  DateTimeColumn get syncedAt => dateTime()();
  IntColumn get itemCount => integer()();
  TextColumn get lastErrorCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class CachedSnapshots extends Table {
  TextColumn get scopeId =>
      text().references(CacheScopes, #id, onDelete: KeyAction.cascade)();
  TextColumn get itemId => text()();
  IntColumn get sortOrder => integer()();
  TextColumn get payloadJson => text()();

  @override
  Set<Column> get primaryKey => {scopeId, itemId};
}

class CacheRead {
  const CacheRead(this.items, this.syncedAt, this.hasCache);

  final List<Map<String, dynamic>> items;
  final DateTime? syncedAt;
  final bool hasCache;
}

@DriftDatabase(tables: [CacheScopes, CachedSnapshots])
class LocalCacheDatabase extends _$LocalCacheDatabase {
  LocalCacheDatabase(super.executor);

  LocalCacheDatabase.open() : super(_openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.addColumn(cacheScopes, cacheScopes.lastErrorCode);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static String scopeId({
    required String environment,
    required String accountId,
    required String role,
    required String collection,
    required String scopeKey,
  }) => jsonEncode([environment, accountId, role, collection, scopeKey]);

  Future<CacheRead> readScope({
    required String environment,
    required String accountId,
    required String role,
    required String collection,
    required String scopeKey,
  }) async {
    final id = scopeId(
      environment: environment,
      accountId: accountId,
      role: role,
      collection: collection,
      scopeKey: scopeKey,
    );
    final scope = await (select(
      cacheScopes,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    if (scope == null) return const CacheRead([], null, false);
    if (scope.syncedAt.toUtc().isBefore(
      DateTime.now().toUtc().subtract(const Duration(days: 30)),
    )) {
      return const CacheRead([], null, false);
    }
    final rows =
        await (select(cachedSnapshots)
              ..where((row) => row.scopeId.equals(id))
              ..orderBy([(row) => OrderingTerm.asc(row.sortOrder)]))
            .get();
    if (rows.length != scope.itemCount) return const CacheRead([], null, false);
    final items = <Map<String, dynamic>>[];
    try {
      for (final row in rows) {
        items.add(jsonDecode(row.payloadJson) as Map<String, dynamic>);
      }
    } catch (_) {
      return const CacheRead([], null, false);
    }
    return CacheRead(items, scope.syncedAt, true);
  }

  Future<void> replaceScope({
    required String environment,
    required String accountId,
    required String role,
    required String collection,
    required String scopeKey,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) itemId,
    DateTime? syncedAt,
  }) async {
    final id = scopeId(
      environment: environment,
      accountId: accountId,
      role: role,
      collection: collection,
      scopeKey: scopeKey,
    );
    final ids = items.map(itemId).toList(growable: false);
    if (ids.any((value) => value.isEmpty) || ids.toSet().length != ids.length) {
      throw const FormatException('Duplicate or empty cache item ID');
    }
    final encoded = items.map(jsonEncode).toList(growable: false);
    final now = syncedAt ?? DateTime.now().toUtc();
    await transaction(() async {
      await into(cacheScopes).insertOnConflictUpdate(
        CacheScopesCompanion.insert(
          id: id,
          environment: environment,
          accountId: accountId,
          role: role,
          collection: collection,
          scopeKey: scopeKey,
          syncedAt: now,
          itemCount: items.length,
          lastErrorCode: const Value(null),
        ),
      );
      await (delete(
        cachedSnapshots,
      )..where((row) => row.scopeId.equals(id))).go();
      await batch(
        (batch) => batch.insertAll(cachedSnapshots, [
          for (var index = 0; index < items.length; index++)
            CachedSnapshotsCompanion.insert(
              scopeId: id,
              itemId: ids[index],
              sortOrder: index,
              payloadJson: encoded[index],
            ),
        ]),
      );
    });
  }

  Future<void> clearAccount(String accountId) async {
    await (delete(
      cacheScopes,
    )..where((row) => row.accountId.equals(accountId))).go();
  }

  Future<void> deleteCollections({
    required String environment,
    required String? accountId,
    required Iterable<String> collections,
  }) async {
    await (delete(cacheScopes)..where(
          (row) =>
              row.environment.equals(environment) &
              (row.accountId.equals('') |
                  row.accountId.equals(accountId ?? '')) &
              row.collection.isIn(collections.toList()),
        ))
        .go();
  }

  Future<void> deleteScope({
    required String environment,
    required String accountId,
    required String role,
    required String collection,
    required String scopeKey,
  }) async {
    final id = scopeId(
      environment: environment,
      accountId: accountId,
      role: role,
      collection: collection,
      scopeKey: scopeKey,
    );
    await (delete(cacheScopes)..where((row) => row.id.equals(id))).go();
  }

  Future<void> pruneOldScopes({
    Duration retention = const Duration(days: 30),
    int maxScopes = 256,
  }) async {
    final cutoff = DateTime.now().toUtc().subtract(retention);
    await (delete(
      cacheScopes,
    )..where((row) => row.syncedAt.isSmallerThanValue(cutoff))).go();
    final scopes = await (select(
      cacheScopes,
    )..orderBy([(row) => OrderingTerm.desc(row.syncedAt)])).get();
    if (scopes.length > maxScopes) {
      await (delete(cacheScopes)..where(
            (row) => row.id.isIn(
              scopes.skip(maxScopes).map((scope) => scope.id).toList(),
            ),
          ))
          .go();
    }
  }

  static QueryExecutor _openConnection() => LazyDatabase(() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    final file = File(
      '${directory.path}${Platform.pathSeparator}safra_cache.sqlite',
    );
    return NativeDatabase.createInBackground(file);
  });
}
