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
  String? _token;

  static PasswordResetEntry? fromToken(String value) =>
      value.length == 43 && _format.hasMatch(value)
      ? PasswordResetEntry._(value)
      : null;

  String? takeToken() {
    final token = _token;
    _token = null;
    return token;
  }

  Future<void> open(GoRouter router) async {
    await router.push<void>(resetPasswordPath, extra: this);
  }
}
