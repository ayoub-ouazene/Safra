import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/locale_controller.dart';
import '../../app/session_gate.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../features/agency/agency_provider.dart';
import '../../providers/api_providers.dart';
import '../../providers/notification_providers.dart';

const _channel = AndroidNotificationChannel(
  'safra_notifications',
  'Safra notifications',
  description: 'Reservation and trip alerts',
  importance: Importance.high,
);

enum PushToggleResult { enabled, disabled, permissionDenied, failed }

final pushControllerProvider = ChangeNotifierProvider<PushController>((ref) {
  final controller = PushController(
    ref.watch(sessionGateProvider),
    ref.watch(notificationsRepositoryProvider),
    ref.watch(sharedPreferencesProvider),
    ref.read(localeControllerProvider).languageCode,
    () {
      ref.invalidate(notificationsProvider);
      ref.invalidate(agencyNotificationsProvider);
    },
  );
  ref.listen(localeControllerProvider, (_, next) {
    controller.setLocale(next.languageCode);
  });
  unawaited(controller.start());
  return controller;
});

class PushController extends ChangeNotifier with WidgetsBindingObserver {
  PushController(
    this._gate,
    this._repository,
    this._preferences,
    this._locale,
    this._refreshInbox,
  ) {
    _gate.addListener(_sessionChanged);
    WidgetsBinding.instance.addObserver(this);
    _sessionChanged();
  }

  final SessionGate _gate;
  final NotificationsRepository _repository;
  final SharedPreferences? _preferences;
  final VoidCallback _refreshInbox;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _messaging;
  GoRouter? _router;
  StreamSubscription<String>? _registration;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  Map<String, dynamic>? _pendingTap;
  String _locale;
  String? _userId;
  String? _fid;
  String? _deviceId;
  String? _registeredLocale;
  String? _registeredFid;
  bool _busy = false;
  bool _disposed = false;

  bool get enabled =>
      _userId != null &&
      (_preferences?.getBool('safra.push.$_userId') ?? false);
  bool get busy => _busy;
  bool get available => _messaging != null;

  Future<void> start() async {
    if (kIsWeb ||
        Firebase.apps.isEmpty ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    final messaging = FirebaseMessaging.instance;
    _messaging = messaging;
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null) return;
        try {
          _queueTap(Map<String, dynamic>.from(jsonDecode(payload) as Map));
        } catch (_) {
          // An invalid local notification payload has no destination.
        }
      },
    );
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);
    } else {
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
    _registration = messaging.onRegistered.listen((fid) {
      unawaited(_onRegistered(fid));
    });
    _foreground = FirebaseMessaging.onMessage.listen((message) {
      unawaited(_onMessage(message));
    });
    _opened = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _queueTap(message.data);
    });
    final initial = await messaging.getInitialMessage();
    if (initial != null) _queueTap(initial.data);
    final localLaunch = await _local.getNotificationAppLaunchDetails();
    final payload = localLaunch?.notificationResponse?.payload;
    if (payload != null) {
      try {
        _queueTap(Map<String, dynamic>.from(jsonDecode(payload) as Map));
      } catch (_) {
        // Ignore a malformed saved payload.
      }
    }
    if (enabled) unawaited(_register());
    _notify();
  }

  void attachRouter(GoRouter router) {
    if (identical(_router, router)) return;
    _router = router;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) _openPendingTap();
    });
  }

  void setLocale(String locale) {
    if (_locale == locale) return;
    _locale = locale;
    if (enabled && _fid != null) unawaited(_onRegistered(_fid!));
  }

  Future<PushToggleResult> setEnabled(bool value) async {
    final userId = _userId;
    final messaging = _messaging;
    if (userId == null || messaging == null || _busy) {
      return PushToggleResult.failed;
    }
    _busy = true;
    _notify();
    try {
      if (value) {
        final permission = await messaging.requestPermission();
        if (permission.authorizationStatus != AuthorizationStatus.authorized &&
            permission.authorizationStatus != AuthorizationStatus.provisional) {
          return PushToggleResult.permissionDenied;
        }
        await _preferences?.setBool('safra.push.$userId', true);
        _notify();
        await _register();
        return PushToggleResult.enabled;
      }
      await _preferences?.setBool('safra.push.$userId', false);
      await _revokeAndUnregister();
      _notify();
      return PushToggleResult.disabled;
    } catch (_) {
      return PushToggleResult.failed;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> signOut() async {
    await _revokeAndUnregister();
  }

  Future<void> _register() async {
    final messaging = _messaging;
    if (messaging == null || !enabled) return;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      for (var attempt = 0; attempt < 10; attempt++) {
        if (await messaging.getAPNSToken() != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      if (await messaging.getAPNSToken() == null) return;
    }
    await messaging.register();
  }

  Future<void> _onRegistered(String fid) async {
    _fid = fid;
    final userId = _userId;
    if (userId == null || !enabled) return;
    if (_deviceId != null &&
        _registeredLocale == _locale &&
        _registeredFid == fid) {
      return;
    }
    try {
      final deviceId = await _repository.registerDevice(
        installationId: fid,
        platform: defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
        locale: _locale,
      );
      if (_userId == userId && _fid == fid && enabled) {
        _deviceId = deviceId;
        _registeredLocale = _locale;
        _registeredFid = fid;
      } else {
        // A sign-out or opt-out may have happened during the API request.
        await _repository.revokeDevice(deviceId);
      }
    } catch (_) {
      // The next registration event or app resume retries this registration.
    }
  }

  Future<void> _revokeAndUnregister({String? previousDeviceId}) async {
    final deviceId = previousDeviceId ?? _deviceId;
    _deviceId = null;
    _registeredLocale = null;
    _registeredFid = null;
    if (deviceId != null) {
      try {
        await _repository.revokeDevice(deviceId);
      } catch (_) {
        // Unregister locally even when the API cannot be reached.
      }
    }
    try {
      await _messaging?.unregister();
    } catch (_) {
      // The server registration is already revoked when reachable.
    }
    _fid = null;
  }

  void _sessionChanged() {
    final next =
        _gate.state == SessionState.agency ||
            _gate.state == SessionState.traveler
        ? _gate.userId
        : null;
    if (_gate.state == SessionState.checking ||
        _gate.state == SessionState.unavailable) {
      return;
    }
    if (_userId == next) {
      _openPendingTap();
      return;
    }
    final wasSignedIn = _userId != null;
    final previousDeviceId = _deviceId;
    _userId = next;
    _deviceId = null;
    _registeredLocale = null;
    _registeredFid = null;
    _notify();
    if (wasSignedIn) {
      unawaited(_finishSessionChange(previousDeviceId));
    } else if (next != null && enabled) {
      unawaited(_register());
    }
    _openPendingTap();
  }

  Future<void> _finishSessionChange(String? previousDeviceId) async {
    await _revokeAndUnregister(previousDeviceId: previousDeviceId);
    if (enabled) await _register();
  }

  Future<void> _onMessage(RemoteMessage message) async {
    if (_userId == null || message.data['recipient_user_id'] != _userId) return;
    _refreshInbox();
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final notification = message.notification;
    if (notification == null) return;
    final id =
        message.data['notification_id'] as String? ?? message.messageId ?? '';
    final numericId = id.hashCode & 0x7fffffff;
    await _local.show(
      id: numericId,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'safra_notifications',
          'Safra notifications',
          channelDescription: 'Reservation and trip alerts',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _queueTap(Map<String, dynamic> data) {
    _pendingTap = data;
    _openPendingTap();
  }

  void _openPendingTap() {
    final data = _pendingTap;
    final userId = _userId;
    final router = _router;
    if (data == null || userId == null || router == null) return;
    _pendingTap = null;
    if (data['recipient_user_id'] != userId) return;
    final notificationId = data['notification_id'] as String?;
    if (notificationId != null) {
      unawaited(
        _repository
            .markRead(notificationId)
            .then((_) {
              _refreshInbox();
            })
            .catchError((_) {}),
      );
    }
    final tripId = data['trip_id'] as String?;
    final reservationId = data['reservation_id'] as String?;
    final announcementId = data['announcement_id'] as String?;
    if (_gate.state == SessionState.agency) {
      router.go(
        reservationId != null
            ? '/agency/reservations/$reservationId'
            : tripId != null
            ? '/agency/trips/$tripId'
            : '/agency/alerts',
      );
    } else if (announcementId != null && tripId != null) {
      router.go('/traveler/trips/$tripId/announcements/$announcementId');
    } else if (reservationId != null) {
      router.go('/traveler/reservations/$reservationId');
    } else if (tripId != null) {
      router.go(
        Uri(
          path: '/traveler/trip-details',
          queryParameters: {'trip_id': tripId},
        ).toString(),
      );
    } else {
      router.go('/traveler?tab=2');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && enabled) unawaited(_register());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _gate.removeListener(_sessionChanged);
    WidgetsBinding.instance.removeObserver(this);
    _registration?.cancel();
    _foreground?.cancel();
    _opened?.cancel();
    super.dispose();
  }
}
