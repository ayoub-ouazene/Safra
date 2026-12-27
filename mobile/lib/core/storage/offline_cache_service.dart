import 'dart:async';
import 'dart:convert';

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
    this.onCollectionUpdated,
  });

  final LocalCacheDatabase database;
  final ConnectivityService connection;
  final OfflineAccount? Function() currentAccount;
  final void Function() onUpdated;
  final void Function() onUnauthorized;
  final void Function(String collection)? onCollectionUpdated;
  final Map<String, Future<Object?>> _inFlight = {};
  final Map<String, ({Object? value, DateTime at, int version, int epoch})>
  _live = {};
  final Map<String, JsonLoader> _observed = {};
  final Map<String, DateTime> _lastAttempt = {};
  final Map<String, int> _collectionVersion = {};
  final Map<String, int> _discardedVersion = {};
  final Map<String, int> _savedVersion = {};
  final Map<String, int> _accountEpoch = {};
  final Set<String> _deniedKeys = {};
  Future<void> _storageOperation = Future.value();
  bool _disposed = false;

  Future<T> _withStorage<T>(Future<T> Function() action) {
    final result = _storageOperation.then((_) => action());
    _storageOperation = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> invalidateCollections(
    Iterable<String> collections, {
    bool discardSaved = true,
  }) async {
    final changedCollections = collections.toSet();
    final accountId = currentAccount()?.userId;
    _lastAttempt.clear();
    for (final collection in changedCollections) {
      _collectionVersion[collection] =
          (_collectionVersion[collection] ?? 0) + 1;
      if (discardSaved) {
        _discardedVersion[collection] = _collectionVersion[collection]!;
      }
    }
    if (discardSaved) {
      try {
        await _withStorage(
          () => database.deleteCollections(
            environment: ApiConfig.baseUrl,
            accountId: accountId,
            collections: changedCollections,
          ),
        );
      } catch (_) {
        // The in-memory version check also rejects obsolete saved snapshots.
      }
    }
    if (!_disposed) onUpdated();
    if (!_disposed) {
      for (final collection in changedCollections) {
        onCollectionUpdated?.call(collection);
      }
    }
  }

  Future<Object?> readThrough({
    required String collection,
    required String scopeKey,
    required JsonLoader remote,
    String? fallbackScopeKey,
    bool isPublic = false,
    Object? Function(Object?)? sanitize,
    void Function(Object?)? validate,
    bool observeForReconnect = true,
  }) async {
    if (_disposed) {
      throw const ApiException(
        'Cache closed.',
        null,
        code: 'REQUEST_CANCELLED',
      );
    }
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
    final epoch = _accountEpoch[account.userId] ?? 0;
    bool validAccount() =>
        !_disposed &&
        (isPublic ||
            (_sameAccount(account) &&
                epoch == (_accountEpoch[account.userId] ?? 0)));
    final version = _collectionVersion[collection] ?? 0;
    Future<Object?> refresh({bool background = false}) => _refresh(
      key: key,
      account: account,
      collection: collection,
      scopeKey: scopeKey,
      remote: remote,
      sanitize: sanitize,
      validate: validate,
      isPublic: isPublic,
      epoch: epoch,
      notifyData: background,
    );
    _observed.remove(key);
    if (observeForReconnect) {
      _observed[key] = () => refresh(background: true);
      if (_observed.length > 64) _observed.remove(_observed.keys.first);
    }

    final live = _live[key];
    if (connection.canUseBackend &&
        validAccount() &&
        live != null &&
        live.epoch == epoch &&
        live.version == version &&
        DateTime.now().difference(live.at) < const Duration(seconds: 30)) {
      return live.value;
    }

    CacheRead cached;
    try {
      await _storageOperation;
      cached = await database.readScope(
        environment: ApiConfig.baseUrl,
        accountId: account.userId,
        role: account.role,
        collection: collection,
        scopeKey: scopeKey,
      );
      if (!cached.hasCache && fallbackScopeKey != null) {
        cached = await database.readScope(
          environment: ApiConfig.baseUrl,
          accountId: account.userId,
          role: account.role,
          collection: collection,
          scopeKey: fallbackScopeKey,
        );
      }
    } catch (_) {
      cached = const CacheRead([], null, false);
    }
    if (!validAccount()) {
      throw const ApiException(
        'Session changed.',
        null,
        code: 'REQUEST_CANCELLED',
      );
    }
    if (_deniedKeys.contains(key) ||
        (_savedVersion[key] ?? 0) < (_discardedVersion[collection] ?? 0)) {
      cached = const CacheRead([], null, false);
    }
    if (cached.hasCache && cached.items.length == 1) {
      try {
        validate?.call(cached.items.single['value']);
      } catch (_) {
        cached = const CacheRead([], null, false);
      }
    }
    final hasSaved = cached.hasCache && cached.items.length == 1;
    if (!connection.canUseBackend) {
      if (hasSaved) return cached.items.single['value'];
      throw const OfflineCacheMiss();
    }
    if (hasSaved && connection.showingSavedData) {
      final attempted = _lastAttempt[key];
      if (attempted == null ||
          DateTime.now().difference(attempted) >= const Duration(seconds: 30)) {
        unawaited(refresh(background: true).catchError((Object _) => null));
      }
      return cached.items.single['value'];
    }
    try {
      return await refresh();
    } catch (error) {
      final status = _statusOf(error);
      // Revoked, forbidden or removed resources must never fall back to cache.
      if (hasSaved &&
          validAccount() &&
          version == (_collectionVersion[collection] ?? 0) &&
          status != 401 &&
          status != 403 &&
          status != 404 &&
          status != 410 &&
          !(error is ApiException && error.code == 'REQUEST_CANCELLED')) {
        connection.reportRequestFailure();
        return cached.items.single['value'];
      }
      rethrow;
    }
  }

  int? _statusOf(Object error) => error is ApiException
      ? error.statusCode
      : error is DioException
      ? error.response?.statusCode
      : null;

  Future<Object?> _refresh({
    required String key,
    required OfflineAccount account,
    required String collection,
    required String scopeKey,
    required JsonLoader remote,
    required bool isPublic,
    required int epoch,
    required bool notifyData,
    Object? Function(Object?)? sanitize,
    void Function(Object?)? validate,
  }) {
    final version = _collectionVersion[collection] ?? 0;
    final flightKey = '$key:$version:$epoch';
    final existing = _inFlight[flightKey];
    if (existing != null) return existing;
    _lastAttempt[key] = DateTime.now();
    if (_lastAttempt.length > 256) _lastAttempt.remove(_lastAttempt.keys.first);
    bool valid() =>
        !_disposed &&
        version == (_collectionVersion[collection] ?? 0) &&
        (isPublic ||
            (_sameAccount(account) &&
                epoch == (_accountEpoch[account.userId] ?? 0)));
    void ensureValid() {
      if (!valid()) {
        throw const ApiException(
          'Session or data changed.',
          null,
          code: 'REQUEST_CANCELLED',
        );
      }
    }

    final future = () async {
      try {
        ensureValid();
        final value = await remote();
        validate?.call(value);
        ensureValid();
        _deniedKeys.remove(key);
        final safeValue = sanitize == null ? value : sanitize(value);
        // Keep complete responses only in memory. Disk snapshots may omit
        // participant data and must not replace a live editable response.
        _live[key] = (
          value: value,
          at: DateTime.now(),
          version: version,
          epoch: epoch,
        );
        if (_live.length > 256) _live.remove(_live.keys.first);
        var saved = false;
        try {
          await _withStorage(() async {
            ensureValid();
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
            if (!valid()) {
              await database.deleteScope(
                environment: ApiConfig.baseUrl,
                accountId: account.userId,
                role: account.role,
                collection: collection,
                scopeKey: scopeKey,
              );
              ensureValid();
            }
            _savedVersion[key] = version;
            saved = true;
          });
        } catch (_) {
          // The validated API response is usable even if offline storage fails.
          ensureValid();
        }
        try {
          await database.pruneOldScopes();
        } catch (_) {
          // Retention cleanup should not turn a successful refresh into an error.
        }
        ensureValid();
        if (saved) onUpdated();
        if (notifyData) onCollectionUpdated?.call(collection);
        return value;
      } catch (error) {
        final status = _statusOf(error);
        if ((status == 401 ||
                status == 403 ||
                status == 404 ||
                status == 410) &&
            valid()) {
          final newlyDenied = _deniedKeys.add(key);
          _live.remove(key);
          try {
            await _withStorage(() async {
              if (!valid()) return;
              await database.deleteScope(
                environment: ApiConfig.baseUrl,
                accountId: account.userId,
                role: account.role,
                collection: collection,
                scopeKey: scopeKey,
              );
            });
          } catch (_) {
            /* Preserve the API failure if local storage also fails. */
          }
          if (valid()) {
            if (newlyDenied) onUpdated();
            if (status == 401) onUnauthorized();
          }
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
    var successes = 0;
    // Sequential requests avoid flooding the backend after reconnection.
    for (final entry in _observed.entries.toList()) {
      if (_disposed || !connection.canUseBackend) break;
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
    required void Function(Object?) validate,
    bool isPublic = false,
  }) async {
    final account = isPublic
        ? const OfflineAccount('', 'public')
        : currentAccount();
    if (account == null) return null;
    final key = LocalCacheDatabase.scopeId(
      environment: ApiConfig.baseUrl,
      accountId: account.userId,
      role: account.role,
      collection: collection,
      scopeKey: scopeKey,
    );
    if (_deniedKeys.contains(key) ||
        (_savedVersion[key] ?? 0) < (_discardedVersion[collection] ?? 0)) {
      return null;
    }
    try {
      final cached = await database.readScope(
        environment: ApiConfig.baseUrl,
        accountId: account.userId,
        role: account.role,
        collection: collection,
        scopeKey: scopeKey,
      );
      if (!cached.hasCache ||
          cached.items.length != 1 ||
          (!isPublic && !_sameAccount(account))) {
        return null;
      }
      validate(cached.items.single['value']);
      return cached.syncedAt;
    } catch (_) {
      return null;
    }
  }

  void forgetAccount(String accountId) {
    _accountEpoch[accountId] = (_accountEpoch[accountId] ?? 0) + 1;
    bool belongsTo(String key) => (jsonDecode(key) as List)[1] == accountId;
    _observed.removeWhere((key, _) => belongsTo(key));
    _live.removeWhere((key, _) => belongsTo(key));
    _savedVersion.removeWhere((key, _) => belongsTo(key));
    _lastAttempt.removeWhere((key, _) => belongsTo(key));
  }

  Future<void> clearAccount(String accountId) {
    forgetAccount(accountId);
    return _withStorage(() => database.clearAccount(accountId));
  }

  void dispose() {
    _disposed = true;
    _live.clear();
    _observed.clear();
    _lastAttempt.clear();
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
