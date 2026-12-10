import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../core/network/api_client_provider.dart';
import '../core/security/token_storage.dart';
import '../core/security/offline_session_store.dart';
import '../data/repositories/auth_repository.dart';
import '../providers/api_providers.dart'
    show authRepositoryProvider, tokenStorageProvider;

export '../providers/api_providers.dart' show authRepositoryProvider;

final sessionGateProvider = Provider<SessionGate>((ref) {
  final gate = SessionGate(
    ref.watch(apiClientProvider),
    ref.watch(authRepositoryProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
  ref.onDispose(() => unawaited(gate.close()));
  return gate;
});

enum SessionState { checking, guest, traveler, agency, unavailable }

@immutable
class SessionSnapshot {
  const SessionSnapshot(this.status, {this.userId});

  final SessionState status;
  final String? userId;
}

class SessionGate extends Cubit<SessionSnapshot> {
  SessionGate(
    Object clientOrTokens,
    this._auth, {
    bool checkOnStart = true,
    TokenStorage? tokenStorage,
    OfflineSessionStore? offlineStore,
  }) : _client = clientOrTokens is ApiClient
           ? clientOrTokens
           : ApiClient(tokenStorage: clientOrTokens as TokenStorage),
       _tokens =
           tokenStorage ??
           (clientOrTokens is TokenStorage
               ? clientOrTokens
               : const TokenStorage()),
       _offlineStore = offlineStore ?? const OfflineSessionStore(),
       super(const SessionSnapshot(SessionState.checking)) {
    _routerRefresh = _SessionRouterRefresh(stream);
    _changes = _client.sessionChanges.listen((signedIn) {
      if (signedIn) {
        unawaited(check());
      } else {
        ++_checkId;
        _expiryTimer?.cancel();
        unawaited(_offlineStore.clear().catchError((Object _) {}));
        _setState(SessionState.guest);
      }
    });
    if (checkOnStart) unawaited(check());
  }

  final ApiClient _client;
  final AuthRepository _auth;
  final TokenStorage _tokens;
  final OfflineSessionStore _offlineStore;
  late final _SessionRouterRefresh _routerRefresh;
  Timer? _expiryTimer;
  late final StreamSubscription<bool> _changes;
  int _checkId = 0;

  SessionState get status => state.status;
  String? get userId => state.userId;
  Listenable get routerRefreshListenable => _routerRefresh;

  @visibleForTesting
  void setStateForTest(SessionState value, [String? userId]) =>
      _setState(value, userId);

  Future<void> check({bool keepCurrentState = false}) async {
    final id = ++_checkId;
    if (!keepCurrentState) _setState(SessionState.checking);
    try {
      if (!await _client.hasStoredSession()) {
        if (id == _checkId) _setState(SessionState.guest);
        return;
      }
      if (id != _checkId) return;
      final session = await _auth.session();
      if (id != _checkId) return;
      if (session.accountStatus == 'active' && session.userId.isNotEmpty) {
        _expiryTimer?.cancel();
        try {
          await _offlineStore.save(session);
        } catch (_) {
          // Online access remains available if device secure storage fails.
        }
        if (id != _checkId) return;
        switch (session.accountType) {
          case 'agency_owner':
            _setState(SessionState.agency, session.userId);
            return;
          case 'traveler':
            _setState(SessionState.traveler, session.userId);
            return;
        }
      }
      await _client.clearSession();
    } on ApiException catch (error) {
      if (id != _checkId) return;
      if (error.statusCode == 401 || error.statusCode == 403) {
        await _client.clearSession();
      } else {
        await _restoreOffline(id);
      }
    } catch (_) {
      await _restoreOffline(id);
    }
  }

  Future<void> _restoreOffline(int id) async {
    try {
      final token = await _tokens.readAccessToken();
      final session = await _offlineStore.readForAccessToken(token);
      if (id != _checkId) return;
      if (session == null || token == null) {
        _setState(SessionState.unavailable);
        return;
      }
      _setState(
        session.accountType == 'agency_owner'
            ? SessionState.agency
            : SessionState.traveler,
        session.userId,
      );
      _expiryTimer?.cancel();
      final expiry = OfflineSessionStore.expirationOf(token);
      if (expiry != null) {
        final remaining = expiry.difference(DateTime.now().toUtc());
        if (remaining > Duration.zero) {
          _expiryTimer = Timer(remaining, () => unawaited(check()));
        }
      }
    } catch (_) {
      if (id == _checkId) _setState(SessionState.unavailable);
    }
  }

  void signedOut() {
    ++_checkId;
    _expiryTimer?.cancel();
    unawaited(_offlineStore.clear().catchError((Object _) {}));
    _setState(SessionState.guest);
  }

  void _setState(SessionState state, [String? userId]) {
    if (this.state.status == state && this.state.userId == userId) return;
    emit(SessionSnapshot(state, userId: userId));
  }

  @override
  Future<void> close() async {
    ++_checkId;
    _expiryTimer?.cancel();
    await _changes.cancel();
    await _routerRefresh.dispose();
    await super.close();
  }
}

class _SessionRouterRefresh extends ChangeNotifier {
  _SessionRouterRefresh(Stream<SessionSnapshot> states) {
    _subscription = states.listen((_) => notifyListeners());
  }

  late final StreamSubscription<SessionSnapshot> _subscription;

  @override
  Future<void> dispose() async {
    await _subscription.cancel();
    super.dispose();
  }
}
