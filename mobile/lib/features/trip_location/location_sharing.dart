import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../providers/api_providers.dart';

const _channel = MethodChannel('com.safra.app/trip_location');

Future<void> stopTripSharing([String? reservationId]) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await _channel.invokeMethod<void>('stop', reservationId);
  } on PlatformException {
    // The notification can still stop a running service.
  } on MissingPluginException {
    // No native service in widget tests.
  }
}

class LocationSharing extends ConsumerStatefulWidget {
  const LocationSharing({super.key, required this.reservationId});
  final String reservationId;

  @override
  ConsumerState<LocationSharing> createState() => _LocationSharingState();
}

class _LocationSharingState extends ConsumerState<LocationSharing>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _active = false;
  bool _hasFix = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sync();
    // Read only the local service state, including stops from the notification.
    _timer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!_busy &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _sync();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_busy && state == AppLifecycleState.resumed) _sync();
  }

  Future<void> _sync() async {
    try {
      final id = await _channel.invokeMethod<String>('active');
      final active = id == widget.reservationId;
      final hasFix =
          active &&
          await _channel.invokeMethod<bool>(
                'hasRecentUpload',
                widget.reservationId,
              ) ==
              true;
      if (mounted && (active != _active || hasFix != _hasFix)) {
        setState(() {
          _active = active;
          _hasFix = hasFix;
          if (active) _error = null;
        });
      }
    } on PlatformException {
      if (mounted) setState(() => _error = 'failed');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_active) {
        await stopTripSharing(widget.reservationId);
        await _sync();
        return;
      }
      final status = await _channel.invokeMethod<String>('prepare');
      if (!mounted) return;
      if (status != 'ok') {
        _error = status ?? 'failed';
        return;
      }
      final dio = ref.read(dioProvider);
      final elapsed = Stopwatch()..start();
      final response = await dio.post<Map<String, dynamic>>(
        '/reservations/${widget.reservationId}/location',
      );
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final grant = response.data!;
      final l10n = context.l10n;
      final started = await _channel.invokeMethod<bool>('start', {
        'reservation': widget.reservationId,
        'key': grant['key'],
        'seconds':
            (grant['duration_seconds'] as int) - elapsed.elapsed.inSeconds - 1,
        'url':
            '${dio.options.baseUrl.replaceFirst(RegExp(r'/+$'), '')}/trip-location',
        'title': l10n.liveActive,
        'body': l10n.liveNotification,
        'stop': l10n.liveStop,
      });
      if (started != true) _error = 'failed';
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await _sync();
      if (!_active) _error = 'failed';
    } catch (_) {
      _error = 'failed';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  _active ? Icons.my_location : Icons.location_on_outlined,
                  color: colors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    !_active
                        ? l.liveConsent
                        : _hasFix
                        ? l.liveActive
                        : l.liveAcquiring,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(l.liveExplain, style: Theme.of(context).textTheme.bodySmall),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(switch (_error) {
                'disabled' => l.liveDisabled,
                'permission' => l.livePermission,
                'busy' => l.liveBusy,
                _ => l.liveError,
              }, style: TextStyle(color: colors.error)),
              if (_error == 'disabled' || _error == 'permission')
                TextButton(
                  onPressed: () =>
                      _channel.invokeMethod<void>('settings', _error),
                  child: Text(l.liveSettings),
                ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _busy ? null : _toggle,
              style: _active
                  ? FilledButton.styleFrom(backgroundColor: colors.error)
                  : null,
              icon: Icon(
                _active ? Icons.stop_circle_outlined : Icons.share_location,
              ),
              label: Text(_active ? l.liveStop : l.liveStart),
            ),
          ],
        ),
      ),
    );
  }
}
