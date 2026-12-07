import 'dart:async';

import 'package:dio/dio.dart';

import '../network/api_client.dart';
import '../network/api_config.dart';
import '../network/connectivity_service.dart';
import 'local_cache_database.dart';

class OfflineAccount {
  const OfflineAccount(this.userId, this.role);
  final String userId;
  final String role;
}

class OfflineCacheMiss implements Exception {
  const OfflineCacheMiss();
  static const message =
      'This information has not been saved on this device. Connect to the internet to load it.';
  @override
  String toString() => message;
}

typedef JsonLoader = Future<Object?> Function();

class OfflineCacheService {
  OfflineCacheService({
    required this.database,
    required this.connection,
    required this.currentAccount,
    required this.onUpdated,
    required this.onUnauthorized,
  });

  final LocalCacheDatabase database;
  final ConnectivityService connection;
  final OfflineAccount? Function() currentAccount;
  final void Function() onUpdated;
  final void Function() onUnauthorized;
  final Map<String, Future<Object?>> _inFlight = {};
  final Map<String, DateTime> _lastAttempt = {};
  final Map<String, JsonLoader> _observed = {};
  final Map<String, int> _collectionVersion = {};

  void invalidateCollections(Iterable<String> collections) {
    for (final collection in collections) {
      _collectionVersion[collection] =
          (_collectionVersion[collection] ?? 0) + 1;
    }
    _lastAttempt.clear();
  }

  Future<Object?> readThrough({
    required String collection,
    required String scopeKey,
    required JsonLoader remote,
    bool isPublic = false,
    Object? Function(Object?)? sanitize,
    void Function(Object?)? validate,
  }) async {
    final account = isPublic
        ? const OfflineAccount('', 'public')
        : currentAccount();
    if (account == null) {
      if (!connection.canUseBackend) throw const OfflineCacheMiss();
      return remote();
    }
    final key = LocalCacheDatabase.scopeId(
      environment: ApiConfig.baseUrl,
      accountId: account.userId,
      role: account.role,
      collection: collection,
      scopeKey: scopeKey,
    );
    Future<Object?> refresh() => _refresh(
      key: key,
      account: account,
      collection: collection,
      scopeKey: scopeKey,
      remote: remote,
      sanitize: sanitize,
      validate: validate,
      isPublic: isPublic,
    );
    _observed.remove(key);
    _observed[key] = refresh;
    if (_observed.length > 16) _observed.remove(_observed.keys.first);

    CacheRead cached;
    try {
      cached = await database.readScope(
        environment: ApiConfig.baseUrl,
        accountId: account.userId,
        role: account.role,
        collection: collection,
        scopeKey: scopeKey,
      );
    } catch (_) {
      cached = const CacheRead([], null, false);
    }
    if (cached.hasCache && cached.items.length == 1) {
      try {
        validate?.call(cached.items.single['value']);
      } catch (_) {
        cached = const CacheRead([], null, false);
      }
    }
    if (cached.hasCache && cached.items.length == 1) {
      if (connection.canUseBackend && _shouldRefresh(key)) {
        unawaited(refresh().catchError((Object _) => null));
      }
      return cached.items.single['value'];
    }
    if (!connection.canUseBackend) throw const OfflineCacheMiss();
    return refresh();
  }

  bool _shouldRefresh(String key) {
    final last = _lastAttempt[key];
    return last == null ||
        DateTime.now().difference(last) > const Duration(seconds: 30);
  }

  Future<Object?> _refresh({
    required String key,
    required OfflineAccount account,
    required String collection,
    required String scopeKey,
    required JsonLoader remote,
    required bool isPublic,
    Object? Function(Object?)? sanitize,
    void Function(Object?)? validate,
  }) {
    final version = _collectionVersion[collection] ?? 0;
    final flightKey = '$key:$version';
    final existing = _inFlight[flightKey];
    if (existing != null) return existing;
    _lastAttempt[key] = DateTime.now();
    final future = () async {
      try {
        if (!isPublic && !_sameAccount(account)) return null;
        final value = await remote();
        validate?.call(value);
        if ((!isPublic && !_sameAccount(account)) ||
            version != (_collectionVersion[collection] ?? 0)) {
          return value;
        }
        final safeValue = sanitize == null ? value : sanitize(value);
        await database.replaceScope(
          environment: ApiConfig.baseUrl,
          accountId: account.userId,
          role: account.role,
          collection: collection,
          scopeKey: scopeKey,
          items: [
            {'value': safeValue},
          ],
          itemId: (_) => 'response',
        );
        if (!isPublic && !_sameAccount(account)) {
          await database.deleteScope(
            environment: ApiConfig.baseUrl,
            accountId: account.userId,
            role: account.role,
            collection: collection,
            scopeKey: scopeKey,
          );
          return value;
        }
        try {
          await database.pruneOldScopes();
        } catch (_) {
          // Retention cleanup should not turn a successful refresh into an error.
        }
        onUpdated();
        return value;
      } catch (error) {
        final status = error is ApiException
            ? error.statusCode
            : error is DioException
            ? error.response?.statusCode
            : null;
        if ((status == 401 || status == 403) &&
            (isPublic || _sameAccount(account))) {
          await database.deleteScope(
            environment: ApiConfig.baseUrl,
            accountId: account.userId,
            role: account.role,
            collection: collection,
            scopeKey: scopeKey,
          );
          onUpdated();
          if (status == 401) onUnauthorized();
        }
        rethrow;
      }
    }();
    _inFlight[flightKey] = future;
    future
        .whenComplete(() => _inFlight.remove(flightKey))
        .catchError((Object _) => null);
    return future;
  }

  bool _sameAccount(OfflineAccount expected) {
    final now = currentAccount();
    return now?.userId == expected.userId && now?.role == expected.role;
  }

  Future<int> synchronizeObserved() async {
    _lastAttempt.clear();
    var successes = 0;
    // Sequential requests avoid flooding the backend after reconnection.
    for (final entry in _observed.entries.toList()) {
      if (!connection.canUseBackend) break;
      try {
        await entry.value();
        successes++;
      } catch (_) {
        // Keep the last valid snapshot. The screen can still show its timestamp.
      }
    }
    return successes;
  }

  Future<DateTime?> lastSynced({
    required String collection,
    required String scopeKey,
    bool isPublic = false,
  }) async {
    final account = isPublic
        ? const OfflineAccount('', 'public')
        : currentAccount();
    if (account == null) return null;
    try {
      final cached = await database.readScope(
        environment: ApiConfig.baseUrl,
        accountId: account.userId,
        role: account.role,
        collection: collection,
        scopeKey: scopeKey,
      );
      return cached.hasCache ? cached.syncedAt : null;
    } catch (_) {
      return null;
    }
  }

  void forgetAccount(String accountId) {
    _observed.removeWhere((key, _) => key.contains('"$accountId"'));
    _lastAttempt.removeWhere((key, _) => key.contains('"$accountId"'));
  }

  void guardMutation() {
    if (!connection.canUseBackend) {
      throw const ApiException(
        'Connect to the internet to complete this action.',
        null,
        code: 'OFFLINE_ACTION',
      );
    }
  }
}
