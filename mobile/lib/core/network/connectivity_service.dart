import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_config.dart';

enum SafraConnection { checking, online, offline, backendUnavailable, syncing }

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final service = ConnectivityService();
  ref.onDispose(() => unawaited(service.close()));
  service.start();
  return service;
});

final connectionStatusProvider = Provider<SafraConnection>((ref) {
  final service = ref.watch(connectivityServiceProvider);
  final subscription = service.stream.listen((_) => ref.invalidateSelf());
  ref.onDispose(() => unawaited(subscription.cancel()));
  return service.status;
});

@immutable
class ConnectivitySnapshot {
  const ConnectivitySnapshot({required this.status, required this.revision});

  final SafraConnection status;
  final int revision;
}

class ConnectivityService extends Cubit<ConnectivitySnapshot>
    with WidgetsBindingObserver {
  ConnectivityService({
    Future<List<ConnectivityResult>> Function()? checkInterfaces,
    Stream<List<ConnectivityResult>>? interfaceChanges,
    Future<bool> Function()? checkBackend,
    SafraConnection initialStatus = SafraConnection.checking,
  }) : _checkInterfaces = checkInterfaces ?? Connectivity().checkConnectivity,
       _interfaceChanges =
           interfaceChanges ?? Connectivity().onConnectivityChanged,
       _checkBackend = checkBackend ?? _defaultBackendCheck,
       _status = initialStatus,
       super(ConnectivitySnapshot(status: initialStatus, revision: 0)) {
    _refreshListenable = _ConnectivityRefreshListenable(stream);
  }

  final Future<List<ConnectivityResult>> Function() _checkInterfaces;
  final Stream<List<ConnectivityResult>> _interfaceChanges;
  final Future<bool> Function() _checkBackend;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _debounce;
  Timer? _retry;
  int _sequence = 0;
  int _failures = 0;
  int _restorations = 0;
  int _refreshRequests = 0;
  int _revision = 0;
  late final _ConnectivityRefreshListenable _refreshListenable;
  bool _started = false;
  bool _disposed = false;
  SafraConnection _status;

  SafraConnection get status => _status;
  Listenable get refreshListenable => _refreshListenable;
  int get restorations => _restorations;
  int get refreshRequests => _refreshRequests;
  // A failed health probe is advisory. Let actual API requests (including
  // user-triggered retries) establish reachability while an interface exists.
  bool get canUseBackend => _status != SafraConnection.offline;
  bool get showingSavedData =>
      _status == SafraConnection.offline ||
      _status == SafraConnection.backendUnavailable;

  void reportRequestFailure() {
    if (_disposed || _status == SafraConnection.offline) return;
    _sequence++;
    _setStatus(SafraConnection.backendUnavailable);
    _retry?.cancel();
    _retryLater();
  }

  void reportRequestSuccess() {
    if (_disposed ||
        _status == SafraConnection.offline ||
        _status == SafraConnection.syncing) {
      return;
    }
    _sequence++;
    _retry?.cancel();
    _failures = 0;
    final restored = _status == SafraConnection.backendUnavailable;
    if (restored) {
      _restorations++;
      _refreshRequests++;
    }
    _setStatus(SafraConnection.online);
    _scheduleOnlineCheck();
  }

  void _scheduleOnlineCheck() {
    if (_started) {
      _retry = Timer(const Duration(seconds: 30), () => unawaited(check()));
    }
  }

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
    if (state == AppLifecycleState.resumed) {
      _scheduleCheck();
    }
  }

  void _scheduleCheck({bool refreshAfterSuccess = false}) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 500),
      () => unawaited(check(refreshAfterSuccess: refreshAfterSuccess)),
    );
  }

  Future<void> check({bool refreshAfterSuccess = false}) async {
    if (_disposed) return;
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
        if (_status != SafraConnection.syncing) {
          _setStatus(SafraConnection.online);
        }
        if (wasDisconnected) {
          _restorations++;
        }
        if (wasDisconnected || refreshAfterSuccess) {
          _refreshRequests++;
          _publish();
        }
        _scheduleOnlineCheck();
      } else {
        // A health-check failure alone must not override successful API traffic.
        if (_status != SafraConnection.online &&
            _status != SafraConnection.syncing) {
          _setStatus(SafraConnection.backendUnavailable);
        }
        _retryLater();
      }
    } catch (_) {
      if (sequence != _sequence) return;
      if (_status != SafraConnection.online &&
          _status != SafraConnection.syncing) {
        _setStatus(SafraConnection.backendUnavailable);
      }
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
    _publish();
  }

  void _publish() {
    emit(ConnectivitySnapshot(status: _status, revision: ++_revision));
  }

  static Future<bool> _defaultBackendCheck() async {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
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
  Future<void> close() async {
    _disposed = true;
    _sequence++;
    _debounce?.cancel();
    _retry?.cancel();
    await _subscription?.cancel();
    await _refreshListenable.dispose();
    if (_started) WidgetsBinding.instance.removeObserver(this);
    await super.close();
  }
}

class _ConnectivityRefreshListenable extends ChangeNotifier {
  _ConnectivityRefreshListenable(Stream<ConnectivitySnapshot> states) {
    _subscription = states.listen((_) => notifyListeners());
  }

  late final StreamSubscription<ConnectivitySnapshot> _subscription;

  @override
  Future<void> dispose() async {
    await _subscription.cancel();
    super.dispose();
  }
}
