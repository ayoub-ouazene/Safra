import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../app/session_gate.dart';

final _tripPath = RegExp(
  r'^/trips/([0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12})$',
  caseSensitive: false,
);

String? parseTripAppLink(String link, {required String trustedHost}) {
  final uri = Uri.tryParse(link);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host != trustedHost ||
      uri.hasPort ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return _tripPath.firstMatch(uri.path)?.group(1);
}

class TripAppLinks {
  TripAppLinks(this._router, this._gate);

  static const channel = MethodChannel('com.safra.app/trip_links');
  final GoRouter _router;
  final SessionGate _gate;
  String? _pending;
  bool _scheduled = false;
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
      final host = payload['host'];
      final link = payload['link'];
      if (host == null || link == null) return;
      _pending = parseTripAppLink(link, trustedHost: host);
      _schedule();
    } on MissingPluginException {
      // Native channel is only installed on Android.
    } on PlatformException {
      // Keep the current screen if Android cannot provide a link.
    }
  }

  void _schedule() {
    if (_disposed ||
        _scheduled ||
        _pending == null ||
        _gate.state == SessionState.checking ||
        _gate.state == SessionState.unavailable) {
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (_disposed || _pending == null) return;
      final id = _pending!;
      _pending = null;
      switch (_gate.state) {
        case SessionState.traveler:
          _router.go(
            Uri(
              path: '/traveler/trip-details',
              queryParameters: {'trip_id': id},
            ).toString(),
          );
        case SessionState.agency:
          _router.go('/agency/shared-trips/$id');
        case SessionState.guest:
          _router.go('/auth-method?mode=signin');
        case SessionState.checking:
        case SessionState.agencyCheckin:
        case SessionState.unavailable:
          _pending = id;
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
