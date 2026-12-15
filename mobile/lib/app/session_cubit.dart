import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/network/api_client.dart';
import '../core/security/offline_session_store.dart';
import '../core/security/token_storage.dart';
import '../data/repositories/auth_repository.dart';

enum SessionState { checking, guest, traveler, agency, unavailable }

typedef SessionSnapshot = ({SessionState status, String? userId});

class SessionCubit extends Cubit<SessionSnapshot> {
  SessionCubit(
    Object clientOrTokens,
    this._auth, {
    bool checkOnStart = true,
    TokenStorage? tokenStorage,
    OfflineSessionStore? offlineStore,
  }) : _ownsClient = clientOrTokens is TokenStorage,
       _client = clientOrTokens is ApiClient
           ? clientOrTokens
           : ApiClient(tokenStorage: clientOrTokens as TokenStorage),
       _tokens =
           tokenStorage ??
           (clientOrTokens is TokenStorage
               ? clientOrTokens
               : const TokenStorage()),
       _offlineStore = offlineStore ?? const OfflineSessionStore(),
       super((status: SessionState.checking, userId: null)) {
    _refresh = ValueNotifier(state);
    _changes = _client.sessionChanges.listen((signedIn) {
      if (signedIn) {
        unawaited(check());
      } else {
        signedOut();
      }
    });
    if (checkOnStart) unawaited(check());
  }

  final bool _ownsClient;
  final ApiClient _client;
  final AuthRepository _auth;
  final TokenStorage _tokens;
  final OfflineSessionStore _offlineStore;
  late final ValueNotifier<SessionSnapshot> _refresh;
  Timer? _expiryTimer;
  late final StreamSubscription<bool> _changes;
  int _checkId = 0;

  SessionState get status => state.status;
  String? get userId => state.userId;
  Listenable get refresh => _refresh;

  @visibleForTesting
  void setStateForTest(SessionState value, [String? userId]) =>
      _setState(value, userId);

  Future<void> check({bool keepCurrentState = false}) async {
    if (isClosed) return;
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

  Future<void> logout({
    required Future<void> Function() detachDevice,
    required bool localOnly,
  }) async {
    final owner = state;
    await detachDevice();
    if (!isClosed && state == owner) await _auth.logout(localOnly: localOnly);
  }

  void signedOut() {
    ++_checkId;
    _expiryTimer?.cancel();
    unawaited(_offlineStore.clear().catchError((Object _) {}));
    _setState(SessionState.guest);
  }

  void _setState(SessionState state, [String? userId]) {
    if (isClosed || this.state == (status: state, userId: userId)) return;
    emit((status: state, userId: userId));
    // Router and account-scoped caches must see logout synchronously.
    _refresh.value = this.state;
  }

  @override
  Future<void> close() async {
    ++_checkId;
    _expiryTimer?.cancel();
    _refresh.dispose();
    await Future.wait([_changes.cancel(), super.close()]);
    if (_ownsClient) _client.close();
  }
}
