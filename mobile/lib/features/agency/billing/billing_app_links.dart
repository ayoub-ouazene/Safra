import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/session_gate.dart';

class BillingAppLinks {
  BillingAppLinks(this._router, this._gate);

  static const channel = MethodChannel('com.safra.app/billing_links');
  final GoRouter _router;
  final SessionGate _gate;
  bool _pending = false;
  bool _disposed = false;

  void start() {
    _gate.addListener(_schedule);
    channel.setMethodCallHandler((call) async {
      if (call.method == 'linkAvailable') await _take();
    });
    unawaited(_take());
  }

  Future<void> _take() async {
    try {
      final payload = await channel.invokeMapMethod<String, String?>(
        'takeLink',
      );
      if (_disposed || payload == null) return;
      final uri = Uri.tryParse(payload['link'] ?? '');
      if (uri?.scheme != 'https' ||
          uri?.host != payload['host'] ||
          uri?.hasPort == true ||
          uri?.path != '/billing/return' ||
          uri?.userInfo.isNotEmpty == true) {
        return;
      }
      _pending = true;
      _schedule();
    } on MissingPluginException {
      // Android native link channel is not installed on other platforms.
    } on PlatformException {
      // Keep the current page if the link cannot be read.
    }
  }

  void _schedule() {
    if (_disposed || !_pending) return;
    if (_gate.state == SessionState.checking ||
        _gate.state == SessionState.unavailable) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !_pending) return;
      _pending = false;
      if (_gate.state == SessionState.agency) {
        // The checkout opened from this page in the normal flow. Replacing
        // the same location discards its navigation history, leaving Back
        // with nowhere to go when the browser returns to Safra.
        if (_router.routeInformationProvider.value.uri.path !=
            '/agency/billing') {
          _router.push('/agency/billing');
        }
      } else if (_gate.state == SessionState.guest) {
        _router.go('/auth-method?mode=signin');
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void dispose() {
    _disposed = true;
    _gate.removeListener(_schedule);
    channel.setMethodCallHandler(null);
  }
}
