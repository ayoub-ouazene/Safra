import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_session.dart';

final authSessionProvider = NotifierProvider<AuthSessionNotifier, AuthSession>(
  AuthSessionNotifier.new,
);

final class AuthSessionNotifier extends Notifier<AuthSession> {
  @override
  AuthSession build() => const AuthSession.signedOut();

  void signInAsTraveler() => state = const AuthSession.traveler();

  void signInAsAgencyOwner() => state = const AuthSession.agencyOwner();

  void signOut() => state = const AuthSession.signedOut();
}
