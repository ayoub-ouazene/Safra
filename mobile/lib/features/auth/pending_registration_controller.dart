import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_config.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/security/token_storage.dart';
import '../../data/models/auth_models.dart';
import '../../data/models/email_registration_models.dart';
import '../../data/repositories/auth_repository.dart';
import '../../providers/api_providers.dart';
import 'registration_validation.dart';

enum RegistrationPhase {
  idle,
  starting,
  restoring,
  awaiting,
  verifying,
  resending,
  refreshing,
  expired,
  cancelled,
  completed,
  recoverable,
}

enum RegistrationIssue {
  offline,
  unavailable,
  storage,
  invalidCode,
  missing,
  changed,
  ended,
  duplicate,
  invalidEmail,
  invalidFields,
  rateLimited,
  cooldown,
  exhausted,
}

class PendingRegistrationView {
  const PendingRegistrationView({
    this.phase = RegistrationPhase.idle,
    this.role,
    this.maskedEmail,
    this.expiresAt,
    this.status,
    this.issue,
    this.fieldErrors = const {},
    this.retryAt,
    this.resumeRoute = false,
    this.signInRequired = false,
  });

  final RegistrationPhase phase;
  final RegistrationRole? role;
  final String? maskedEmail;
  final DateTime? expiresAt;
  final RegistrationStatus? status;
  final RegistrationIssue? issue;
  final Map<RegistrationField, String> fieldErrors;
  final DateTime? retryAt;
  final bool resumeRoute;
  final bool signInRequired;

  bool get busy => switch (phase) {
    RegistrationPhase.starting ||
    RegistrationPhase.restoring ||
    RegistrationPhase.verifying ||
    RegistrationPhase.resending ||
    RegistrationPhase.refreshing => true,
    _ => false,
  };

  bool get active =>
      phase == RegistrationPhase.awaiting ||
      phase == RegistrationPhase.recoverable;
}

final registrationClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final pendingRegistrationProvider =
    NotifierProvider<PendingRegistrationController, PendingRegistrationView>(
      PendingRegistrationController.new,
    );

class _Continuation {
  const _Continuation({
    required this.id,
    required this.credential,
    required this.role,
    required this.maskedEmail,
    required this.expiresAt,
  });

  final String id;
  final String credential;
  final RegistrationRole role;
  final String maskedEmail;
  final DateTime expiresAt;

  static _Continuation? read(String value) {
    final json = jsonDecode(value) as Map<String, dynamic>;
    if (json['api'] != ApiConfig.baseUrl) return null;
    return _Continuation(
      id: json['id'] as String,
      credential: json['credential'] as String,
      role: RegistrationRole.parse(json['role'] as String),
      maskedEmail: json['email_hint'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }

  String encode() => jsonEncode({
    'api': ApiConfig.baseUrl,
    'id': id,
    'credential': credential,
    'role': role.accountType,
    'email_hint': maskedEmail,
    'expires_at': expiresAt.toUtc().toIso8601String(),
  });
}

class PendingRegistrationController extends Notifier<PendingRegistrationView> {
  late TokenStorage _storage;
  late AuthRepository _auth;
  _Continuation? _pending;
  RegistrationStatus? _server;
  Future<void> _storageQueue = Future<void>.value();
  Object? _startOwner;
  String? _cooldownChecked;
  DateTime? _retryAt;
  RegistrationIssue? _retryReason;
  int _attempt = 0;
  bool _resume = false;
  bool _restored = false;
  bool _requiresStatus = false;

  DateTime get now => ref.read(registrationClockProvider)();
  bool get _offline =>
      ref.read(connectionStatusProvider) == SafraConnection.offline;
  bool _current(int attempt) => attempt == _attempt;

  @override
  PendingRegistrationView build() {
    _storage = ref.read(tokenStorageProvider);
    _auth = ref.read(authRepositoryProvider);
    ref.onDispose(() => ++_attempt);
    return const PendingRegistrationView();
  }

  void _publish(
    RegistrationPhase phase, {
    RegistrationIssue? issue,
    Map<RegistrationField, String> fieldErrors = const {},
    RegistrationRole? role,
    bool signInRequired = false,
  }) {
    state = PendingRegistrationView(
      phase: phase,
      role: _pending?.role ?? role ?? state.role,
      maskedEmail: _pending?.maskedEmail ?? state.maskedEmail,
      expiresAt: _pending?.expiresAt ?? state.expiresAt,
      status: _server,
      issue: issue,
      fieldErrors: fieldErrors,
      retryAt: _retryAt,
      resumeRoute: _resume,
      signInRequired: signInRequired,
    );
  }

  Future<void> _storageWrite(Future<void> Function() operation) {
    final next = _storageQueue.then((_) => operation());
    _storageQueue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  void _clearSaved() => unawaited(
    _storageWrite(_storage.clearPendingRegistration).catchError((Object _) {}),
  );

  Future<void> restore() async {
    if (_restored || _attempt != 0) return;
    _restored = true;
    final attempt = _attempt;
    try {
      final raw = await _storage.readPendingRegistration();
      if (!_current(attempt) || raw == null) return;
      final saved = _Continuation.read(raw);
      final authExists =
          (await _storage.readAccessToken())?.isNotEmpty == true ||
          (await _storage.readRefreshToken())?.isNotEmpty == true;
      if (!_current(attempt)) return;
      if (authExists || saved == null) {
        _clearSaved();
        return;
      }
      _pending = saved;
      _resume = true;
      if (_offline) {
        if (!now.isBefore(saved.expiresAt)) {
          _publish(RegistrationPhase.restoring);
          _finish(RegistrationPhase.expired);
        } else {
          _publish(
            RegistrationPhase.recoverable,
            issue: RegistrationIssue.offline,
          );
        }
      } else {
        await _refresh(saved, attempt, RegistrationPhase.restoring);
      }
    } catch (_) {
      if (_current(attempt)) _clearSaved();
    }
  }

  Future<bool> start({
    required Object owner,
    required RegistrationRole role,
    required String email,
    required Future<RegistrationStart> Function() submit,
  }) async {
    if (state.phase == RegistrationPhase.starting && _startOwner == owner) {
      return false;
    }
    if (_pending == null &&
        state.issue == RegistrationIssue.rateLimited &&
        _retrying) {
      return false;
    }
    if (_pending != null) abandon();
    final attempt = ++_attempt;
    _startOwner = owner;
    _resume = false;
    _server = null;
    _requiresStatus = false;
    _retryAt = null;
    _retryReason = null;
    state = PendingRegistrationView(
      phase: RegistrationPhase.starting,
      role: role,
    );
    if (_offline) {
      _publish(RegistrationPhase.recoverable, issue: RegistrationIssue.offline);
      return false;
    }
    try {
      final result = await submit();
      final status = result.status;
      final pending = _Continuation(
        id: status.id,
        credential: result.credential,
        role: status.role,
        maskedEmail: _mask(email),
        expiresAt: status.expiresAt,
      );
      if (!_current(attempt) || status.role != role) {
        _cancelRemote(pending);
        if (_current(attempt)) {
          _publish(
            RegistrationPhase.recoverable,
            issue: RegistrationIssue.unavailable,
          );
        }
        return false;
      }
      _pending = pending;
      var persisted = true;
      try {
        await _storageWrite(() async {
          if (_current(attempt)) {
            await _storage.savePendingRegistration(pending.encode());
          }
        });
      } catch (_) {
        persisted = false;
      }
      if (!_current(attempt)) return false;
      _accept(status, issue: persisted ? null : RegistrationIssue.storage);
      return true;
    } catch (error) {
      if (_current(attempt)) {
        _handleFailure(error, fieldErrors: registrationFieldErrors(error));
      }
      return false;
    }
  }

  static String _mask(String email) {
    final at = email.lastIndexOf('@');
    if (at <= 0) return '';
    return '${String.fromCharCode(email.runes.first)}•••${email.substring(at)}';
  }

  void consumeResume() {
    if (!_resume) return;
    _resume = false;
    _publish(
      state.phase,
      issue: state.issue,
      signInRequired: state.signInRequired,
    );
  }

  void releaseStart(Object owner) {
    if (_startOwner == owner && state.phase == RegistrationPhase.starting) {
      abandon(deferState: true);
    }
  }

  void leaveRegistrationForm(RegistrationRole role) {
    if (state.phase == RegistrationPhase.starting && state.role == role) {
      abandon(deferState: true);
    }
  }

  void leaveVerification() {
    if (_pending != null) abandon(deferState: true);
  }

  void abandon({bool deferState = false}) {
    final pending = _pending;
    final attempt = ++_attempt;
    _pending = null;
    _startOwner = null;
    _server = null;
    _resume = false;
    _retryAt = null;
    _retryReason = null;
    _clearSaved();
    if (pending != null) _cancelRemote(pending);
    void reset() {
      if (_current(attempt)) {
        state = PendingRegistrationView(
          phase: RegistrationPhase.cancelled,
          role: state.role,
        );
      }
    }

    if (deferState) {
      scheduleMicrotask(reset);
    } else {
      reset();
    }
  }

  void _cancelRemote(_Continuation pending) => unawaited(
    _auth
        .cancelRegistration(pending.id, pending.credential)
        .catchError((Object _) {}),
  );

  void _finish(
    RegistrationPhase phase, {
    RegistrationIssue? issue,
    bool signIn = false,
  }) {
    _pending = null;
    _server = null;
    _retryAt = null;
    _retryReason = null;
    _clearSaved();
    _publish(phase, issue: issue, signInRequired: signIn);
  }

  void _accept(RegistrationStatus status, {RegistrationIssue? issue}) {
    final pending = _pending!;
    if (status.id != pending.id || status.role != pending.role) {
      throw const FormatException('Mismatched registration status');
    }
    if (status.challenge?.id != _server?.challenge?.id) _cooldownChecked = null;
    _server = status;
    _requiresStatus = false;
    switch (status.life) {
      case RegistrationLife.pending:
        _publish(RegistrationPhase.awaiting, issue: issue);
      case RegistrationLife.completed:
        _finish(RegistrationPhase.completed, signIn: true);
      case RegistrationLife.expired:
        _finish(RegistrationPhase.expired);
      case RegistrationLife.cancelled:
        _finish(RegistrationPhase.cancelled);
    }
  }

  Future<void> refresh() async {
    final pending = _pending;
    if (pending == null || state.busy) return;
    if (_offline) {
      _publish(RegistrationPhase.recoverable, issue: RegistrationIssue.offline);
      return;
    }
    await _refresh(pending, _attempt, RegistrationPhase.refreshing);
  }

  Future<void> _refresh(
    _Continuation pending,
    int attempt,
    RegistrationPhase phase,
  ) async {
    _publish(phase);
    try {
      final status = await _auth.registrationStatus(
        pending.id,
        pending.credential,
      );
      if (_current(attempt)) _accept(status);
    } catch (error) {
      if (_current(attempt)) _handleFailure(error);
    }
  }

  void tick() {
    final pending = _pending;
    if (pending == null || state.busy) return;
    final challenge = _server?.challenge;
    final currentTime = now;
    if (!currentTime.isBefore(pending.expiresAt) ||
        (challenge != null && !currentTime.isBefore(challenge.expiresAt))) {
      _finish(RegistrationPhase.expired);
      return;
    }
    if (_retryAt case final until? when !currentTime.isBefore(until)) {
      final clearIssue = state.issue == _retryReason;
      _retryAt = null;
      _retryReason = null;
      _publish(state.phase, issue: clearIssue ? null : state.issue);
    }
    if (challenge != null &&
        !_offline &&
        _server?.resendAvailable == false &&
        state.issue != RegistrationIssue.exhausted &&
        !currentTime.isBefore(challenge.resendAfter) &&
        _cooldownChecked != challenge.id) {
      _cooldownChecked = challenge.id;
      unawaited(refresh());
    }
  }

  bool get canResend =>
      state.active &&
      !_offline &&
      _pending != null &&
      !_requiresStatus &&
      _server != null &&
      !_retrying &&
      _server!.resendAvailable &&
      (_server!.challenge == null ||
          now.isBefore(_server!.challenge!.expiresAt));

  bool get canVerify =>
      state.active &&
      !_offline &&
      _pending != null &&
      !_requiresStatus &&
      (!_retrying || _retryReason == RegistrationIssue.cooldown) &&
      state.issue != RegistrationIssue.exhausted &&
      _server?.challenge?.canVerify == true &&
      now.isBefore(_server!.challenge!.expiresAt);

  bool get _retrying => _retryAt != null && now.isBefore(_retryAt!);

  Future<void> resend() async {
    if (!canResend) return;
    final pending = _pending!;
    final previousId = _server?.challenge?.id;
    final attempt = _attempt;
    _publish(RegistrationPhase.resending);
    try {
      final result = await _auth.resendRegistration(
        pending.id,
        pending.credential,
        previousId,
      );
      if (_current(attempt)) _accept(result);
    } catch (error) {
      if (!_current(attempt)) return;
      final issue = _classify(error);
      if (issue == RegistrationIssue.changed ||
          issue == RegistrationIssue.unavailable) {
        await _recoverChallenge(pending, attempt, previousId, error);
      } else {
        _handleFailure(error);
      }
    }
  }

  Future<void> _recoverChallenge(
    _Continuation pending,
    int attempt,
    String? previousId,
    Object failure,
  ) async {
    _requiresStatus = true;
    try {
      final status = await _auth.registrationStatus(
        pending.id,
        pending.credential,
      );
      if (!_current(attempt)) return;
      _accept(
        status,
        issue: status.challenge?.id == previousId ? _classify(failure) : null,
      );
    } catch (error) {
      if (_current(attempt)) _handleFailure(error);
    }
  }

  Future<void> verify(String code) async {
    if (!canVerify || !RegExp(r'^[0-9]{6}$').hasMatch(code)) return;
    final pending = _pending!;
    final challengeId = _server!.challenge!.id;
    final attempt = _attempt;
    final sessionGeneration = _auth.sessionGeneration;
    _publish(RegistrationPhase.verifying);
    AuthResponse? auth;
    try {
      auth = await _auth.verifyRegistration(
        pending.id,
        pending.credential,
        challengeId,
        code,
      );
      if (!_current(attempt)) {
        _discard(auth);
        return;
      }
      if (auth.accountType != pending.role.accountType ||
          auth.accessToken.isEmpty ||
          auth.refreshToken.isEmpty) {
        _discard(auth);
        _finish(RegistrationPhase.completed, signIn: true);
        return;
      }
      final installed = await _auth.installGuardedSession(
        auth,
        expectedGeneration: sessionGeneration,
        isCurrent: () => _current(attempt),
        onCommitted: () => _finish(RegistrationPhase.completed),
      );
      if (!installed) {
        _discard(auth);
        if (_current(attempt)) {
          _finish(RegistrationPhase.completed, signIn: true);
        }
      }
    } catch (error) {
      if (auth != null) _discard(auth);
      if (!_current(attempt)) return;
      final issue = _classify(error);
      if (auth != null) {
        _finish(RegistrationPhase.completed, signIn: true);
      } else if (issue == RegistrationIssue.unavailable ||
          issue == RegistrationIssue.invalidCode ||
          issue == RegistrationIssue.changed) {
        await _recoverChallenge(pending, attempt, challengeId, error);
      } else {
        _handleFailure(error);
      }
    }
  }

  void _discard(AuthResponse auth) {
    if (auth.refreshToken.isEmpty) return;
    unawaited(_auth.discardSession(auth).catchError((Object _) {}));
  }

  static RegistrationIssue _classify(Object error) => switch (error) {
    ApiException(code: 'REGISTRATION_CODE_INVALID') =>
      RegistrationIssue.invalidCode,
    ApiException(code: 'REGISTRATION_NOT_FOUND') => RegistrationIssue.missing,
    ApiException(code: 'REGISTRATION_CHALLENGE_CHANGED') =>
      RegistrationIssue.changed,
    ApiException(code: 'REGISTRATION_ENDED') => RegistrationIssue.ended,
    ApiException(code: 'ACCOUNT_ALREADY_EXISTS') => RegistrationIssue.duplicate,
    ApiException(code: 'REGISTRATION_EMAIL_INVALID') =>
      RegistrationIssue.invalidEmail,
    ApiException(code: 'REQUEST_VALIDATION_FAILED') =>
      RegistrationIssue.invalidFields,
    ApiException(code: 'REGISTRATION_RATE_LIMITED') =>
      RegistrationIssue.rateLimited,
    ApiException(code: 'REGISTRATION_RESEND_COOLDOWN') =>
      RegistrationIssue.cooldown,
    ApiException(code: 'REGISTRATION_ATTEMPTS_EXHAUSTED') =>
      RegistrationIssue.exhausted,
    ApiException(statusCode: 429) => RegistrationIssue.rateLimited,
    _ => RegistrationIssue.unavailable,
  };

  void _handleFailure(
    Object error, {
    Map<RegistrationField, String> fieldErrors = const {},
  }) {
    if (error is ApiException && error.code == 'REGISTRATION_COMPLETED') {
      _finish(RegistrationPhase.completed, signIn: true);
      return;
    }
    final issue = _offline ? RegistrationIssue.offline : _classify(error);
    if (issue == RegistrationIssue.missing ||
        issue == RegistrationIssue.ended) {
      _finish(RegistrationPhase.expired, issue: issue);
      return;
    }
    final details = error is ApiException ? error.details : null;
    final seconds = details is Map ? details['retry_after_seconds'] : null;
    if (seconds is num &&
        seconds.isFinite &&
        seconds > 0 &&
        (issue == RegistrationIssue.rateLimited ||
            issue == RegistrationIssue.cooldown)) {
      _retryAt = now.add(Duration(seconds: seconds.ceil()));
      _retryReason = issue;
    }
    _publish(
      RegistrationPhase.recoverable,
      issue: issue,
      fieldErrors: issue == RegistrationIssue.offline ? const {} : fieldErrors,
    );
  }
}
