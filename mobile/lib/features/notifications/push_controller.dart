import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/locale_controller.dart' show sharedPreferencesProvider;
import '../../app/session_gate.dart';
import '../../data/repositories/notifications_repository.dart';
import '../../providers/api_providers.dart';
import '../../providers/offline_cache_providers.dart';

const _channel = AndroidNotificationChannel(
  'safra_notifications',
  'Safra notifications',
  description: 'Reservation and trip alerts',
  importance: Importance.high,
);

String _deviceKey(String userId) => 'safra.push.device.$userId';

@visibleForTesting
bool pushTargetsUser(String? userId, Map<String, dynamic> data) {
  if (userId == null) return false;
  final recipient = data['recipient_user_id'];
  return recipient == null || recipient == userId;
}

@visibleForTesting
bool pushChannelBlocked(List<AndroidNotificationChannel>? channels) =>
    channels?.any(
      (channel) =>
          channel.id == _channel.id && channel.importance == Importance.none,
    ) ??
    false;

@visibleForTesting
Set<String> pushAffectedCollections(
  SessionState role,
  Map<String, dynamic> data, {
  bool includeNotifications = true,
}) {
  final collections = <String>{if (includeNotifications) 'notifications'};
  final hasReservation = data['reservation_id'] != null;
  final hasTrip = data['trip_id'] != null;
  final hasAnnouncement = data['announcement_id'] != null;
  if (role == SessionState.traveler) {
    if (hasReservation) {
      collections.addAll([
        'traveler_reservations',
        'traveler_reservation_detail',
      ]);
    }
    if (hasAnnouncement) collections.add('traveler_announcements');
  } else if (role == SessionState.agency) {
    if (hasReservation) {
      collections.addAll([
        'agency_reservations',
        'agency_reservation_detail',
        'agency_waiting_list',
      ]);
    }
    if (hasAnnouncement) collections.add('agency_announcements');
    if (hasTrip) collections.add('agency_trips');
  }
  if (hasTrip && !hasAnnouncement) {
    collections.addAll(['public_trips', 'public_trip_detail']);
  }
  return collections;
}

enum PushToggleResult { enabled, disabled, pending, permissionDenied, failed }

final pushControllerProvider = ChangeNotifierProvider<PushController>((ref) {
  final controller = PushController(
    ref.watch(sessionGateProvider),
    ref.read(notificationsRepositoryProvider),
    ref.watch(sharedPreferencesProvider),
    (data, {includeNotifications = true}) {
      final gate = ref.read(sessionGateProvider);
      if (!pushTargetsUser(gate.userId, data) ||
          (gate.state != SessionState.traveler &&
              gate.state != SessionState.agency)) {
        return;
      }
      final collections = pushAffectedCollections(
        gate.state,
        data,
        includeNotifications: includeNotifications,
      );
      if (collections.isEmpty) return;
      unawaited(
        ref
            .read(offlineCacheProvider)
            .invalidateCollections(collections, discardSaved: false),
      );
    },
  );
  unawaited(
    controller.start().catchError((Object error) {
      debugPrint('Push setup failed: ${error.runtimeType}');
      controller.markUnavailable();
    }),
  );
  return controller;
});

class PushController extends ChangeNotifier with WidgetsBindingObserver {
  PushController(
    this._gate,
    this._repository,
    this._preferences,
    this._refreshInbox,
  ) {
    _gate.addListener(_sessionChanged);
    WidgetsBinding.instance.addObserver(this);
    _sessionChanged();
  }

  final SessionGate _gate;
  final NotificationsRepository _repository;
  final SharedPreferences? _preferences;
  final void Function(Map<String, dynamic>, {bool includeNotifications})
  _refreshInbox;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _messaging;
  GoRouter? _router;
  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  Map<String, dynamic>? _pendingTap;
  String? _userId;
  String? _token;
  String? _deviceId;
  String? _registeredToken;
  Future<void> _tokenOperation = Future<void>.value();
  bool _busy = false;
  bool _disposed = false;
  bool _permissionGranted = false;
  bool _permissionKnown = false;
  bool _permissionRequested = false;
  bool _recoveringConflict = false;

  bool get _wantsPush =>
      _userId != null &&
      (_preferences?.getBool('safra.push.$_userId') ?? false);
  bool get enabled => _wantsPush && (!_permissionKnown || _permissionGranted);
  bool get _registered =>
      enabled &&
      _deviceId != null &&
      _registeredToken != null &&
      _registeredToken == _token;
  bool get registrationPending => enabled && !_registered;
  bool get permissionBlocked =>
      (_wantsPush || _permissionRequested) &&
      _permissionKnown &&
      !_permissionGranted;
  bool get busy => _busy;
  bool get available => _messaging != null;

  void markUnavailable() {
    _messaging = null;
    _tokenRefresh?.cancel();
    _foreground?.cancel();
    _opened?.cancel();
    _notify();
  }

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
        android: AndroidInitializationSettings('safra_notification_icon'),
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
    await refreshPermission();
    // The server currently stores FCM tokens rather than installation IDs.
    // ignore: deprecated_member_use
    _tokenRefresh = messaging.onTokenRefresh.listen((token) {
      unawaited(_onToken(token));
    });
    _foreground = FirebaseMessaging.onMessage.listen((message) {
      unawaited(_onMessage(message));
    });
    _opened = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _queueTap(message.data);
    });
    try {
      final initial = await messaging.getInitialMessage();
      if (initial != null) _queueTap(initial.data);
      final localLaunch = await _local.getNotificationAppLaunchDetails();
      final payload = localLaunch?.notificationResponse?.payload;
      if (payload != null) {
        _queueTap(Map<String, dynamic>.from(jsonDecode(payload) as Map));
      }
    } catch (_) {
      // Launch payload recovery must not disable token registration.
    }
    if (_wantsPush) unawaited(synchronizeAfterReconnect());
    _notify();
  }

  Future<void> refreshPermission() async {
    final messaging = _messaging;
    if (messaging == null) return;
    try {
      final settings = await messaging.getNotificationSettings();
      _permissionGranted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final allowed = await android?.areNotificationsEnabled();
        if (allowed == false) _permissionGranted = false;
        final channels = await android?.getNotificationChannels();
        if (pushChannelBlocked(channels)) {
          _permissionGranted = false;
        }
      }
      _permissionKnown = true;
      _notify();
    } catch (_) {
      _permissionGranted = false;
      _permissionKnown = true;
      _notify();
    }
  }

  void attachRouter(GoRouter router) {
    if (identical(_router, router)) return;
    _router = router;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) _openPendingTap();
    });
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
        _permissionRequested = true;
        final permission = await messaging.requestPermission();
        _permissionGranted =
            permission.authorizationStatus == AuthorizationStatus.authorized ||
            permission.authorizationStatus == AuthorizationStatus.provisional;
        if (defaultTargetPlatform == TargetPlatform.android) {
          final android = _local
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
          final allowed = await android?.areNotificationsEnabled();
          if (allowed == false) _permissionGranted = false;
          final channels = await android?.getNotificationChannels();
          if (pushChannelBlocked(channels)) {
            _permissionGranted = false;
          }
        }
        _permissionKnown = true;
        if (!_permissionGranted) {
          _notify();
          return PushToggleResult.permissionDenied;
        }
        await _preferences?.setBool('safra.push.$userId', true);
        _notify();
        await _register();
        return _registered
            ? PushToggleResult.enabled
            : PushToggleResult.pending;
      }
      await _preferences?.setBool('safra.push.$userId', false);
      await _tokenOperation;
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
    final previousUserId = _userId;
    _userId = null;
    _notify();
    await _tokenOperation;
    await _revokeAndUnregister(previousUserId: previousUserId);
  }

  Future<void> openNotificationSettings() async {
    await _local.openAppNotificationSettings();
  }

  Future<void> _register() async {
    final messaging = _messaging;
    if (messaging == null || !_wantsPush || !_permissionGranted) return;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      for (var attempt = 0; attempt < 10; attempt++) {
        if (await messaging.getAPNSToken() != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
      if (await messaging.getAPNSToken() == null) return;
    }
    // ignore: deprecated_member_use
    final token = await messaging.getToken();
    if (token != null) await _onToken(token);
  }

  Future<void> synchronizeAfterReconnect() async {
    if (!_wantsPush) return;
    try {
      await refreshPermission();
      await _register();
    } catch (_) {
      // Resume and token refresh provide later retry opportunities.
    }
  }

  Future<void> _onToken(String token) async {
    _token = token;
    _notify();
    final operation = _tokenOperation.then((_) => _registerToken(token));
    _tokenOperation = operation.catchError((Object _) {});
    await operation;
  }

  Future<void> _registerToken(String token) async {
    final userId = _userId;
    if (userId == null ||
        _token != token ||
        !_wantsPush ||
        !_permissionGranted) {
      return;
    }
    if (_deviceId != null && _registeredToken == token) {
      return;
    }
    try {
      final deviceId = await _repository.registerDevice(
        fcmToken: token,
        platform: defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
      );
      if (_userId == userId &&
          _token == token &&
          _wantsPush &&
          _permissionGranted) {
        final oldDeviceId =
            _deviceId ?? _preferences?.getString(_deviceKey(userId));
        _deviceId = deviceId;
        _registeredToken = token;
        try {
          await _preferences?.setString(_deviceKey(userId), deviceId);
        } catch (_) {
          // Registration succeeded; the next launch can register again.
        }
        _notify();
        if (oldDeviceId != null && oldDeviceId != deviceId) {
          try {
            await _repository.revokeDevice(oldDeviceId);
          } catch (_) {
            // The old token expires independently of this registration.
          }
        }
      } else {
        // A sign-out or opt-out may have happened during the API request.
        await _repository.revokeDevice(deviceId);
      }
    } on DioException catch (error) {
      if (error.response?.statusCode == 409 &&
          !_recoveringConflict &&
          _userId == userId &&
          _token == token) {
        // A previous account can still own this installation's old token.
        // Rotate it once and register the replacement for the current user.
        _recoveringConflict = true;
        try {
          final messaging = _messaging;
          // ignore: deprecated_member_use
          await messaging?.deleteToken();
          // ignore: deprecated_member_use
          final replacement = await messaging?.getToken();
          if (replacement != null && replacement != token) {
            _token = replacement;
            _notify();
            await _registerToken(replacement);
          }
        } catch (_) {
          // Resume or token refresh will retry when Firebase is available.
        } finally {
          _recoveringConflict = false;
        }
      }
      // Other network or API failures are retried on reconnect or resume.
    } catch (_) {
      // The next registration event or app resume retries this registration.
    }
  }

  Future<void> _revokeAndUnregister({
    String? previousDeviceId,
    String? previousUserId,
  }) async {
    final accountId = previousUserId ?? _userId;
    final deviceId =
        previousDeviceId ??
        _deviceId ??
        (accountId == null
            ? null
            : _preferences?.getString(_deviceKey(accountId)));
    _deviceId = null;
    _registeredToken = null;
    if (deviceId != null) {
      try {
        await _repository.revokeDevice(deviceId);
      } catch (_) {
        // Unregister locally even when the API cannot be reached.
      }
    }
    if (accountId != null) {
      try {
        await _preferences?.remove(_deviceKey(accountId));
      } catch (_) {
        // Token removal still needs to continue.
      }
    }
    try {
      // ignore: deprecated_member_use
      await _messaging?.deleteToken();
    } catch (_) {
      // The server registration is already revoked when reachable.
    }
    _token = null;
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
    final previousUserId = _userId;
    final previousDeviceId = _deviceId;
    _userId = next;
    _deviceId = null;
    _registeredToken = null;
    _notify();
    if (wasSignedIn) {
      unawaited(_finishSessionChange(previousDeviceId, previousUserId));
    } else if (next != null && _wantsPush) {
      unawaited(synchronizeAfterReconnect());
    }
    _openPendingTap();
  }

  Future<void> _finishSessionChange(
    String? previousDeviceId,
    String? previousUserId,
  ) async {
    await _revokeAndUnregister(
      previousDeviceId: previousDeviceId,
      previousUserId: previousUserId,
    );
    if (_wantsPush) await synchronizeAfterReconnect();
  }

  Future<void> _onMessage(RemoteMessage message) async {
    if (!_wantsPush ||
        !_permissionGranted ||
        !pushTargetsUser(_userId, message.data)) {
      return;
    }
    if (message.data['notification_id'] != null) _refreshInbox(message.data);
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
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'safra_notifications',
          'Safra notifications',
          channelDescription: 'Reservation and trip alerts',
          icon: 'safra_notification_icon',
          color: Color(0xFF147D6B),
          largeIcon: DrawableResourceAndroidBitmap('safra_notification_icon'),
          styleInformation: BigTextStyleInformation(notification.body ?? ''),
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _queueTap(Map<String, dynamic> data) {
    if (data.isEmpty) return;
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
    _refreshInbox(data, includeNotifications: notificationId == null);
    if (notificationId != null) {
      unawaited(
        _repository
            .markRead(notificationId)
            .then<void>((_) {}, onError: (Object _) {}),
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
    if (state == AppLifecycleState.resumed && _wantsPush) {
      unawaited(synchronizeAfterReconnect());
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _gate.removeListener(_sessionChanged);
    WidgetsBinding.instance.removeObserver(this);
    _tokenRefresh?.cancel();
    _foreground?.cancel();
    _opened?.cancel();
    super.dispose();
  }
}
