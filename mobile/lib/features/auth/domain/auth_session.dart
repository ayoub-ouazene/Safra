import 'package:flutter/foundation.dart';

enum AccountType { traveler, agencyOwner }

enum AuthStatus { signedOut, signedIn }

@immutable
final class AuthSession {
  const AuthSession._({required this.status, this.accountType});

  const AuthSession.signedOut() : this._(status: AuthStatus.signedOut);

  const AuthSession.traveler()
    : this._(status: AuthStatus.signedIn, accountType: AccountType.traveler);

  const AuthSession.agencyOwner()
    : this._(status: AuthStatus.signedIn, accountType: AccountType.agencyOwner);

  final AuthStatus status;
  final AccountType? accountType;

  bool get isAuthenticated => status == AuthStatus.signedIn;
  bool get isTraveler => accountType == AccountType.traveler;
  bool get isAgencyOwner => accountType == AccountType.agencyOwner;
}
