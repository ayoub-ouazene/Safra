import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/session_gate.dart';
import 'password_recovery_navigation.dart';

typedef RecoveryAppLink = ({PasswordResetEntry entry, Digest fingerprint});

RecoveryAppLink? parseRecoveryAppLink(
  String link, {
  required String trustedHost,
}) {
  // Match the wire format without decoding or normalizing credentials, paths,
  // extra fragment parameters, or another origin into an accepted URL.
  for (final authority in [trustedHost, '$trustedHost:443']) {
    final prefix = 'https://$authority$resetPasswordPath#token=';
    if (!link.startsWith(prefix)) continue;
    final token = link.substring(prefix.length);
    final entry = PasswordResetEntry.fromToken(token);
    if (entry == null) return null;
    return (entry: entry, fingerprint: sha256.convert(ascii.encode(token)));
  }
  return null;
}

/// Drains the Android activity's single pending link after the router and
/// initial session check are ready. An open reset keeps its own form state.
class PasswordRecoveryAppLinks {
  PasswordRecoveryAppLinks(this._router, this._gate);

  static const channel = MethodChannel('com.safra.app/recovery_links');
  final GoRouter _router;
  final SessionGate _gate;
  RecoveryAppLink? _pending;
  Digest? _openFingerprint;
  bool _scheduled = false;
  bool _disposed = false;

  void start() {
    _gate.addListener(_scheduleNavigation);
    channel.setMethodCallHandler((call) async {
      if (call.method == 'linkAvailable') await _takeLink();
    });
    unawaited(_takeLink());
  }

  Future<void> _takeLink() async {
    final Map<String, String?>? payload;
    try {
      payload = await channel.invokeMapMethod<String, String?>('takeLink');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
    if (_disposed || payload == null) return;
    final host = payload['host'];
    final link = payload['link'];
    if (host == null || host.isEmpty || link == null) return;
    final next = parseRecoveryAppLink(link, trustedHost: host);
    if (next == null) return;
    if (next.fingerprint == _openFingerprint ||
        next.fingerprint == _pending?.fingerprint) {
      next.entry.discard();
      return;
    }
    _pending?.entry.discard();
    _pending = next;
    _scheduleNavigation();
  }

  bool get _canNavigate =>
      !_disposed &&
      _pending != null &&
      _openFingerprint == null &&
      _gate.state != SessionState.checking;

  void _scheduleNavigation() {
    if (!_canNavigate || _scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!_canNavigate) return;
      final next = _pending!;
      _pending = null;
      _openFingerprint = next.fingerprint;
      unawaited(_open(next.entry));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _open(PasswordResetEntry entry) async {
    try {
      await entry.open(_router);
    } catch (_) {
      // A disposed router can reject navigation. Never report a link payload.
    } finally {
      _openFingerprint = null;
      _scheduleNavigation();
    }
  }

  void dispose() {
    _disposed = true;
    _gate.removeListener(_scheduleNavigation);
    channel.setMethodCallHandler(null);
    _pending?.entry.discard();
    _pending = null;
    _openFingerprint = null;
  }
}
