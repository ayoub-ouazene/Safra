import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../data/repositories/auth_repository.dart';
import '../../providers/api_providers.dart';

final passwordRecoveryClockProvider = Provider<DateTime Function()>(
  (_) => DateTime.now,
);

final passwordRecoveryProvider = StateNotifierProvider.autoDispose
    .family<PasswordRecoveryController, PasswordRecoveryState, Object>(
      (ref, _) => PasswordRecoveryController(
        ref.watch(authRepositoryProvider),
        ref.watch(passwordRecoveryClockProvider),
      ),
    );

enum PasswordRecoveryIssue {
  unavailable,
  network,
  invalidInput,
  invalidEmail,
  invalidPassword,
  shortPassword,
  longPassword,
  invalidLink,
  failed,
}

class PasswordRecoveryState {
  const PasswordRecoveryState({
    this.busy = false,
    this.linkRequested = false,
    this.resetComplete = false,
    this.resendSeconds = 0,
    this.issue,
  });

  final bool busy;
  final bool linkRequested;
  final bool resetComplete;
  final int resendSeconds;
  final PasswordRecoveryIssue? issue;

  bool get invalidLink => issue == PasswordRecoveryIssue.invalidLink;

  bool get passwordFieldError => switch (issue) {
    PasswordRecoveryIssue.invalidPassword ||
    PasswordRecoveryIssue.shortPassword ||
    PasswordRecoveryIssue.longPassword => true,
    _ => false,
  };
}

class PasswordRecoveryController extends StateNotifier<PasswordRecoveryState> {
  PasswordRecoveryController(this._auth, this._now)
    : super(const PasswordRecoveryState());

  static const _cooldown = Duration(seconds: 60);
  final AuthRepository _auth;
  final DateTime Function() _now;
  CancelToken? _pending;
  Timer? _resendTimer;

  Future<void> requestLink({
    required String email,
    required String locale,
  }) async {
    if (state.resendSeconds > 0) return;
    await _submit(
      (cancel) => _auth.requestPasswordReset(
        email: email.trim(),
        locale: locale,
        cancelToken: cancel,
      ),
      _startCooldown,
    );
  }

  void _startCooldown() {
    final deadline = _now().add(_cooldown);
    state = PasswordRecoveryState(
      linkRequested: true,
      resendSeconds: _cooldown.inSeconds,
    );
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final remaining = (deadline.difference(_now()).inMilliseconds / 1000)
          .ceil()
          .clamp(0, _cooldown.inSeconds);
      if (remaining == 0) timer.cancel();
      if (remaining != state.resendSeconds) {
        state = PasswordRecoveryState(
          linkRequested: true,
          resendSeconds: remaining,
        );
      }
    });
  }

  Future<bool> confirm({
    required String token,
    required String password,
  }) async {
    if (state.invalidLink || state.resetComplete) return false;
    return _submit(
      (cancel) => _auth.confirmPasswordReset(
        token: token,
        newPassword: password,
        cancelToken: cancel,
      ),
      () => state = const PasswordRecoveryState(resetComplete: true),
    );
  }

  Future<bool> _submit(
    Future<void> Function(CancelToken) operation,
    void Function() completed,
  ) async {
    if (_pending != null || state.busy) return false;
    final cancel = _pending = CancelToken();
    state = const PasswordRecoveryState(busy: true);
    try {
      await operation(cancel);
      if (!mounted || !identical(_pending, cancel)) return false;
      completed();
      return true;
    } on ApiException catch (error) {
      if (mounted && identical(_pending, cancel)) {
        state = PasswordRecoveryState(issue: _issueFor(error));
      }
      return false;
    } catch (_) {
      if (mounted && identical(_pending, cancel)) {
        state = const PasswordRecoveryState(
          issue: PasswordRecoveryIssue.failed,
        );
      }
      return false;
    } finally {
      if (identical(_pending, cancel)) _pending = null;
    }
  }

  PasswordRecoveryIssue _issueFor(ApiException error) {
    if (error.code == 'PASSWORD_RESET_TOKEN_INVALID') {
      return PasswordRecoveryIssue.invalidLink;
    }
    switch (error.statusCode) {
      case null:
        return PasswordRecoveryIssue.network;
      case 503:
        return PasswordRecoveryIssue.unavailable;
      case 422:
        final fields = error.bodyFieldErrors;
        if (fields.containsKey('token')) {
          return PasswordRecoveryIssue.invalidLink;
        }
        if (fields.containsKey('email')) {
          return PasswordRecoveryIssue.invalidEmail;
        }
        return switch (fields['new_password']) {
          'string_too_short' => PasswordRecoveryIssue.shortPassword,
          'string_too_long' => PasswordRecoveryIssue.longPassword,
          null => PasswordRecoveryIssue.invalidInput,
          _ => PasswordRecoveryIssue.invalidPassword,
        };
      default:
        return PasswordRecoveryIssue.failed;
    }
  }

  void fieldChanged() {
    if (state.passwordFieldError ||
        state.issue == PasswordRecoveryIssue.invalidEmail) {
      state = const PasswordRecoveryState();
    }
  }

  void cancel() {
    final pending = _pending;
    _pending = null;
    pending?.cancel();
  }

  @override
  void dispose() {
    cancel();
    _resendTimer?.cancel();
    super.dispose();
  }
}
