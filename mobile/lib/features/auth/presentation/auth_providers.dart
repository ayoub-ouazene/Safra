import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../shared/data/fake_repositories.dart';
import '../../shared/domain/repositories.dart';
import '../domain/auth_session.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FakeAuthRepository(),
);

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession>(
  AuthSessionNotifier.new,
);

final class AuthSessionNotifier extends Notifier<AuthSession> {
  static const _sessionKey = 'safra_development_auth_account_type';

  @override
  AuthSession build() {
    unawaited(_restore());
    ref.onDispose(() {});
    return const AuthSession.signedOut();
  }

  Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .signIn(identifier: identifier, password: password);
    await _setSession(result.accountType);
  }

  Future<void> registerTraveler({
    required String fullName,
    required String identifier,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .registerTraveler(
          fullName: fullName,
          identifier: identifier,
          password: password,
        );
    await _setSession(result.accountType);
  }

  Future<void> signInAsTraveler() => _setSession(AccountType.traveler);
  Future<void> signInAsAgencyOwner() => _setSession(AccountType.agencyOwner);

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AuthSession.signedOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<void> _setSession(AccountType type) async {
    state = type == AccountType.traveler
        ? const AuthSession.traveler()
        : const AuthSession.agencyOwner();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, type.name);
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final type = prefs.getString(_sessionKey);
    if (type == AccountType.traveler.name) state = const AuthSession.traveler();
    if (type == AccountType.agencyOwner.name)
      state = const AuthSession.agencyOwner();
  }
}
