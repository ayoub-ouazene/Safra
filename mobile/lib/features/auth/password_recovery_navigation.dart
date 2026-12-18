import 'dart:async';

import 'package:go_router/go_router.dart';

const forgotPasswordPath = '/forgot-password';
const resetPasswordPath = '/reset-password';

final class PasswordRecoveryPrefill {
  const PasswordRecoveryPrefill(this.email);

  final String email;
}

/// A one-use navigation argument. GoRouter cannot serialize this object and the
/// reset page takes ownership of the token as soon as it is mounted.
final class PasswordResetEntry {
  PasswordResetEntry._(this._token);

  static final _format = RegExp(r'^[A-Za-z0-9_-]{43}$');
  final _closed = Completer<void>();
  String? _token;

  static PasswordResetEntry? fromToken(String value) =>
      value.length == 43 && _format.hasMatch(value)
      ? PasswordResetEntry._(value)
      : null;

  String? takeToken() {
    final token = _token;
    discard();
    return token;
  }

  void discard() => _token = null;

  void close() {
    discard();
    if (!_closed.isCompleted) _closed.complete();
  }

  Future<void> open(GoRouter router) async {
    try {
      // An imperative push completes on pop. The page also closes this entry
      // when go() replaces the stack without completing the push future.
      unawaited(
        router
            .push<void>(resetPasswordPath, extra: this)
            .then<void>((_) => close(), onError: (Object _) => close()),
      );
      await _closed.future;
    } finally {
      close();
    }
  }
}
