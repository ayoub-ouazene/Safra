import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../core/network/api_client_provider.dart';
import '../core/security/token_storage.dart';
import '../core/security/offline_session_store.dart';
import '../core/security/offline_checkin_store.dart';
import '../data/repositories/auth_repository.dart';
import '../features/auth/google_auth_service.dart';
import '../providers/api_providers.dart'
    show authRepositoryProvider, tokenStorageProvider;

export '../providers/api_providers.dart' show authRepositoryProvider;

final sessionGateProvider = Provider<SessionGate>((ref) {
  final gate = SessionGate(
    ref.watch(apiClientProvider),
    ref.watch(authRepositoryProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
    checkinStore: ref.watch(offlineCheckinStoreProvider),
    google: ref.watch(googleAuthProvider),
  );
  ref.onDispose(gate.dispose);
  return gate;
});

enum SessionState {
  checking,
  guest,
  traveler,
  agency,
  agencyCheckin,
  unavailable,
}

class SessionGate extends ChangeNotifier {
  SessionGate(
    Object clientOrTokens,
    this._auth, {
    bool checkOnStart = true,
    TokenStorage? tokenStorage,
    OfflineSessionStore? offlineStore,
    OfflineCheckinStore? checkinStore,
    this.google,
  }) : _client = clientOrTokens is ApiClient
           ? clientOrTokens
           : ApiClient(tokenStorage: clientOrTokens as TokenStorage),
       _tokens =
           tokenStorage ??
           (clientOrTokens is TokenStorage
               ? clientOrTokens
               : const TokenStorage()),
       _offlineStore = offlineStore ?? const OfflineSessionStore(),
       _checkinStore = checkinStore ?? OfflineCheckinStore() {
    _changes = _client.sessionChanges.listen((signedIn) {
      if (signedIn) {
        unawaited(check());
      } else {
        unawaited(google?.clear());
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
  final OfflineCheckinStore _checkinStore;
  final GoogleAuthService? google;
  Timer? _expiryTimer;
  late final StreamSubscription<bool> _changes;
  int _checkId = 0;
  SessionState _state = SessionState.checking;
  String? _userId;
  String? _googleUid;
  String? get googleUid => _googleUid;

  SessionState get state => _state;
  String? get userId => _userId;

  @visibleForTesting
  void setStateForTest(SessionState value, [String? userId]) =>
      _setState(value, userId);

  Future<void> check({bool keepCurrentState = false}) async {
    final id = ++_checkId;
    if (!keepCurrentState) _setState(SessionState.checking);
    try {
      if (!await _client.hasStoredSession()) {
        if (id == _checkId) {
          unawaited(google?.clearIfIdle());
          _setState(SessionState.guest);
        }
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
            _setState(SessionState.agency, session.userId, session.googleUid);
            return;
          case 'traveler':
            _setState(SessionState.traveler, session.userId, session.googleUid);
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
      final expiry = token == null
          ? null
          : OfflineSessionStore.expirationOf(token);
      final now = DateTime.now().toUtc();
      final expired = expiry != null && !expiry.isAfter(now);
      final session = await (expired
          ? _offlineStore.readAgencyForExpiredAccessToken(token)
          : _offlineStore.readForAccessToken(token));
      if (id != _checkId) return;
      if (session == null || token == null) {
        _setState(SessionState.unavailable);
        return;
      }
      if (expired) {
        final trips = await _checkinStore.trips(session.userId);
        if (id != _checkId) return;
        final active =
            trips.values
                .map(
                  (trip) =>
                      DateTime.tryParse(trip['expires_at'] as String? ?? ''),
                )
                .whereType<DateTime>()
                .where((end) => end.isAfter(now))
                .toList()
              ..sort();
        if (active.isEmpty) {
          _setState(SessionState.unavailable);
          return;
        }
        _setState(SessionState.agencyCheckin, session.userId);
        _expiryTimer?.cancel();
        _expiryTimer = Timer(
          active.last.difference(now),
          () => unawaited(check()),
        );
        return;
      }
      _setState(
        session.accountType == 'agency_owner'
            ? SessionState.agency
            : SessionState.traveler,
        session.userId,
        session.googleUid,
      );
      _expiryTimer?.cancel();
      if (expiry != null) {
        _expiryTimer = Timer(expiry.difference(now), () => unawaited(check()));
      }
    } catch (_) {
      if (id == _checkId) _setState(SessionState.unavailable);
    }
  }

  void signedOut() {
    unawaited(google?.clear());
    ++_checkId;
    _expiryTimer?.cancel();
    unawaited(_offlineStore.clear().catchError((Object _) {}));
    _setState(SessionState.guest);
  }

  void _setState(SessionState state, [String? userId, String? googleUid]) {
    if (_state == state && _userId == userId && _googleUid == googleUid) return;
    _googleUid = googleUid;
    _state = state;
    _userId = userId;
    notifyListeners();
  }

  @override
  void dispose() {
    ++_checkId;
    _expiryTimer?.cancel();
    _changes.cancel();
    super.dispose();
  }
}
