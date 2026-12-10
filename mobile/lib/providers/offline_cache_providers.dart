import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/session_gate.dart';
import '../core/network/connectivity_service.dart';
import '../core/storage/local_cache_database.dart';
import '../core/storage/offline_cache_service.dart';
import '../data/cache_snapshot_validation.dart';

final cacheRevisionProvider = StateProvider<int>((ref) => 0);
final cacheCollectionRevisionProvider = StateProvider.family<int, String>(
  (ref, collection) => 0,
);

final offlineAccountProvider = Provider<OfflineAccount?>((ref) {
  final gate = ref.watch(sessionGateProvider);
  final subscription = gate.stream.listen((_) => ref.invalidateSelf());
  ref.onDispose(() => unawaited(subscription.cancel()));
  final id = gate.userId;
  if (id == null) return null;
  return switch (gate.status) {
    SessionState.traveler => OfflineAccount(id, 'traveler'),
    SessionState.agency => OfflineAccount(id, 'agency'),
    _ => null,
  };
});

class CacheScopeKey {
  const CacheScopeKey(this.collection, this.scopeKey, {this.isPublic = false});
  final String collection;
  final String scopeKey;
  final bool isPublic;

  @override
  bool operator ==(Object other) =>
      other is CacheScopeKey &&
      other.collection == collection &&
      other.scopeKey == scopeKey &&
      other.isPublic == isPublic;

  @override
  int get hashCode => Object.hash(collection, scopeKey, isPublic);
}

final lastSyncedProvider = FutureProvider.family<DateTime?, CacheScopeKey>((
  ref,
  key,
) {
  ref.watch(cacheRevisionProvider);
  if (!key.isPublic) ref.watch(offlineAccountProvider);
  return ref
      .watch(offlineCacheProvider)
      .lastSynced(
        collection: key.collection,
        scopeKey: key.scopeKey,
        isPublic: key.isPublic,
        validate: (value) => validateCacheSnapshot(key.collection, value),
      );
});

final localCacheDatabaseProvider = Provider<LocalCacheDatabase>((ref) {
  final database = LocalCacheDatabase.open();
  ref.onDispose(database.close);
  return database;
});

final offlineCacheProvider = Provider<OfflineCacheService>((ref) {
  final cache = OfflineCacheService(
    database: ref.watch(localCacheDatabaseProvider),
    connection: ref.watch(connectivityServiceProvider),
    currentAccount: () {
      final gate = ref.read(sessionGateProvider);
      final userId = gate.userId;
      if (userId == null) return null;
      return switch (gate.status) {
        SessionState.traveler => OfflineAccount(userId, 'traveler'),
        SessionState.agency => OfflineAccount(userId, 'agency'),
        _ => null,
      };
    },
    onUpdated: () => ref.read(cacheRevisionProvider.notifier).state++,
    onCollectionUpdated: (collection) =>
        ref.read(cacheCollectionRevisionProvider(collection).notifier).state++,
    onUnauthorized: () => unawaited(ref.read(sessionGateProvider).check()),
  );
  ref.onDispose(cache.dispose);
  return cache;
});
