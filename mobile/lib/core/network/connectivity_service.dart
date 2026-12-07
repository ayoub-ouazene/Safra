import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_config.dart';

enum SafraConnection { checking, online, offline, backendUnavailable, syncing }

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final service = ConnectivityService();
  ref.onDispose(service.dispose);
  service.start();
  return service;
});

class ConnectivityService extends ChangeNotifier with WidgetsBindingObserver {
  ConnectivityService({
    Future<List<ConnectivityResult>> Function()? checkInterfaces,
    Stream<List<ConnectivityResult>>? interfaceChanges,
    Future<bool> Function()? checkBackend,
    SafraConnection initialStatus = SafraConnection.checking,
  }) : _checkInterfaces = checkInterfaces ?? Connectivity().checkConnectivity,
       _interfaceChanges =
           interfaceChanges ?? Connectivity().onConnectivityChanged,
       _checkBackend = checkBackend ?? _defaultBackendCheck,
       _status = initialStatus;

  final Future<List<ConnectivityResult>> Function() _checkInterfaces;
  final Stream<List<ConnectivityResult>> _interfaceChanges;
  final Future<bool> Function() _checkBackend;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _debounce;
  Timer? _retry;
  int _sequence = 0;
  int _failures = 0;
  int _restorations = 0;
  bool _started = false;
  SafraConnection _status;

  SafraConnection get status => _status;
  int get restorations => _restorations;
  bool get canUseBackend =>
      _status == SafraConnection.online || _status == SafraConnection.syncing;

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _subscription = _interfaceChanges.listen(
      (_) => _scheduleCheck(),
      onError: (_) => _scheduleCheck(),
    );
    unawaited(check());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _scheduleCheck();
  }

  void _scheduleCheck() {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 500),
      () => unawaited(check()),
    );
  }

  Future<void> check() async {
    final sequence = ++_sequence;
    _retry?.cancel();
    try {
      final interfaces = await _checkInterfaces();
      if (sequence != _sequence) return;
      if (interfaces.isEmpty ||
          interfaces.every((result) => result == ConnectivityResult.none)) {
        _failures = 0;
        _setStatus(SafraConnection.offline);
        return;
      }
      final reachable = await _checkBackend();
      if (sequence != _sequence) return;
      if (reachable) {
        _failures = 0;
        final wasDisconnected =
            _status == SafraConnection.offline ||
            _status == SafraConnection.backendUnavailable;
        _setStatus(SafraConnection.online);
        if (wasDisconnected) {
          _restorations++;
          notifyListeners();
        }
      } else {
        _setStatus(SafraConnection.backendUnavailable);
        _retryLater();
      }
    } catch (_) {
      if (sequence != _sequence) return;
      _setStatus(SafraConnection.backendUnavailable);
      _retryLater();
    }
  }

  void setSynchronizing(bool value) {
    if (value && _status == SafraConnection.online) {
      _setStatus(SafraConnection.syncing);
    } else if (!value && _status == SafraConnection.syncing) {
      _setStatus(SafraConnection.online);
    }
  }

  void _retryLater() {
    final delays = [15, 30, 60];
    final seconds = delays[_failures.clamp(0, delays.length - 1)];
    _failures++;
    _retry = Timer(Duration(seconds: seconds), () => unawaited(check()));
  }

  void _setStatus(SafraConnection next) {
    if (_status == next) return;
    _status = next;
    notifyListeners();
  }

  static Future<bool> _defaultBackendCheck() async {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      ),
    );
    try {
      final response = await dio.get<Map<String, dynamic>>('/health');
      return response.statusCode == 200 && response.data?['status'] == 'ok';
    } catch (_) {
      return false;
    } finally {
      dio.close();
    }
  }

  @override
  void dispose() {
    _sequence++;
    _debounce?.cancel();
    _retry?.cancel();
    _subscription?.cancel();
    if (_started) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
