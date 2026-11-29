import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/storage/token_storage.dart';
import '../data/repositories/auth_repository.dart';

enum SessionState { checking, guest, traveler, unavailable }

class SessionGate extends ChangeNotifier {
  SessionGate(this._tokens, this._auth, {bool checkOnStart = true}) {
    if (checkOnStart) check();
  }

  final TokenStorage _tokens;
  final AuthRepository _auth;
  SessionState state = SessionState.checking;

  @visibleForTesting
  void setStateForTest(SessionState value) {
    state = value;
    notifyListeners();
  }

  Future<void> check() async {
    state = SessionState.checking;
    notifyListeners();
    try {
      final access = await _tokens.readAccessToken();
      final refresh = await _tokens.readRefreshToken();
      if ((access == null || access.isEmpty) &&
          (refresh == null || refresh.isEmpty)) {
        state = SessionState.guest;
      } else {
        final session = await _auth.session();
        if (session.accountType == 'traveler' &&
            session.accountStatus == 'active') {
          state = SessionState.traveler;
        } else {
          await _tokens.clear();
          state = SessionState.guest;
        }
      }
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 ||
          error.response?.statusCode == 403) {
        await _tokens.clear();
        state = SessionState.guest;
      } else {
        state = SessionState.unavailable;
      }
    } catch (_) {
      state = SessionState.unavailable;
    }
    notifyListeners();
  }

  void signedIn() {
    state = SessionState.traveler;
    notifyListeners();
  }

  void signedOut() {
    state = SessionState.guest;
    notifyListeners();
  }
}
