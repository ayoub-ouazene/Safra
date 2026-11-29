import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../core/network/api_client_provider.dart';
import '../core/security/token_storage.dart';
import '../data/repositories/auth_repository.dart';
import '../providers/api_providers.dart' show authRepositoryProvider;

export '../providers/api_providers.dart' show authRepositoryProvider;

final sessionGateProvider = Provider<SessionGate>((ref) {
  final gate = SessionGate(
    ref.watch(apiClientProvider),
    ref.watch(authRepositoryProvider),
  );
  ref.onDispose(gate.dispose);
  return gate;
});

enum SessionState { checking, guest, traveler, agency, unavailable }

class SessionGate extends ChangeNotifier {
  SessionGate(Object clientOrTokens, this._auth, {bool checkOnStart = true})
    : _client = clientOrTokens is ApiClient
          ? clientOrTokens
          : ApiClient(tokenStorage: clientOrTokens as TokenStorage) {
    _changes = _client.sessionChanges.listen((signedIn) {
      if (signedIn) {
        unawaited(check());
      } else {
        ++_checkId;
        _setState(SessionState.guest);
      }
    });
    if (checkOnStart) unawaited(check());
  }

  final ApiClient _client;
  final AuthRepository _auth;
  late final StreamSubscription<bool> _changes;
  int _checkId = 0;
  SessionState _state = SessionState.checking;
  String? _userId;

  SessionState get state => _state;
  String? get userId => _userId;

  @visibleForTesting
  void setStateForTest(SessionState value) => _setState(value);

  Future<void> check() async {
    final id = ++_checkId;
    _setState(SessionState.checking);
    try {
      if (!await _client.hasStoredSession()) {
        if (id == _checkId) _setState(SessionState.guest);
        return;
      }
      if (id != _checkId) return;
      final session = await _auth.session();
      if (id != _checkId) return;
      if (session.accountStatus == 'active' && session.userId.isNotEmpty) {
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
        _setState(SessionState.unavailable);
      }
    } catch (_) {
      if (id == _checkId) _setState(SessionState.unavailable);
    }
  }

  void signedIn() {
    ++_checkId;
    _setState(SessionState.traveler);
  }

  void signedOut() {
    ++_checkId;
    _setState(SessionState.guest);
  }

  void _setState(SessionState state, [String? userId]) {
    if (_state == state && _userId == userId) return;
    _state = state;
    _userId = userId;
    notifyListeners();
  }

  @override
  void dispose() {
    ++_checkId;
    _changes.cancel();
    super.dispose();
  }
}