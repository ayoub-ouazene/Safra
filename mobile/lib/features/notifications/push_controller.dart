import 'dart:async';
import 'dart:convert';

import '../reminders/reminder_notifications.dart';
import '../reminders/push_reminder_history.dart';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
String _pendingRevokeKey(String userId) => 'safra.push.pending_revoke.$userId';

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

/// Cache refresh targets shared by push delivery and the in-app inbox.
Set<String> pushAffectedCollections(
  SessionState role,
  Map<String, dynamic> data, {
  bool includeNotifications = true,
}) {
  final collections = <String>{if (includeNotifications) 'notifications'};
  final hasReservation = data['reservation_id'] != null;
  final hasTrip = data['trip_id'] != null;
  final hasAnnouncement = data['announcement_id'] != null;
  final hasMemories = data['type'] == 'trip_memories';
  if (role == SessionState.traveler) {
    if (hasReservation) {
      collections.addAll([
        'traveler_reservations',
        'traveler_reservation_detail',
      ]);
    }
    if (hasAnnouncement) collections.add('traveler_announcements');
    if (hasMemories) collections.add('traveler_reservations');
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
      try {
        unawaited(
          ref
              .read(offlineCacheProvider)
              .invalidateCollections(collections, discardSaved: false)
              .catchError((Object error) {
                debugPrint('Push inbox refresh failed: ${error.runtimeType}');
              }),
        );
      } catch (error) {
        debugPrint('Push inbox refresh failed: ${error.runtimeType}');
      }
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
    this._refreshInbox, {
    FirebaseMessaging? messaging,
  }) {
    _messaging = messaging;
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
  DateTime? _lastRegisteredAt;
  Future<void> _tokenOperation = Future<void>.value();
  Future<void> _accountTransition = Future<void>.value();
  String? _targetUserId;
  int _accountGeneration = 0;
  bool _busy = false;
  bool _disposed = false;
  bool _permissionGranted = false;
  bool _permissionKnown = false;
  bool _permissionRequested = false;
  int? _enableAfterSettings;
  bool _recoveringConflict = false;
  Timer? _registrationRetry;
  int _registrationFailures = 0;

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
  bool canPromptFor(String userId) =>
      available && !busy && _userId == userId && !enabled;

  void markUnavailable() {
    _clearRegistrationRetry();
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
    try {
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
    } catch (error) {
      // Native FCM delivery and device registration can still work.
      _logPushFailure('local notification setup', error);
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _local
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.createNotificationChannel(_channel);
      } catch (error) {
        _logPushFailure('Android notification channel', error);
      }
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
    if (_userId != null) unawaited(synchronizeAfterReconnect());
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
        try {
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
        } catch (error) {
          _logPushFailure('Android notification settings', error);
        }
      }
      _permissionKnown = true;
      _notify();
    } catch (error) {
      _logPushFailure('permission check', error);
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
        await refreshPermission();
        if (!_permissionGranted) {
          await messaging.requestPermission();
          _permissionRequested = true;
          await refreshPermission();
        }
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
      _enableAfterSettings = null;
      if (_preferences case final prefs?) {
        await PushReminderHistory(prefs, userId).defer(DateTime.now());
      }
      _clearRegistrationRetry();
      await _tokenOperation;
      if (_userId == userId) await _revokeAndUnregister();
      _notify();
      return PushToggleResult.disabled;
    } catch (error) {
      _logPushFailure('notification setting', error);
      return PushToggleResult.failed;
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> signOut() async {
    final previousUserId = _userId;
    final previousDeviceId = _deviceId;
    _targetUserId = null;
    ++_accountGeneration;
    _userId = null;
    _deviceId = null;
    _registeredToken = null;
    _lastRegisteredAt = null;
    _notify();
    final operation = _accountTransition.then((_) async {
      await _tokenOperation;
      if (previousUserId != null) {
        await _revokeAndUnregister(
          previousDeviceId: previousDeviceId,
          previousUserId: previousUserId,
        );
      }
    });
    _accountTransition = operation.catchError((Object _) {});
    await operation;
  }

  Future<void> openNotificationSettings() async {
    await _local.openAppNotificationSettings();
  }

  Future<void> enableThroughSettings(String userId) async {
    if (!canPromptFor(userId)) return;
    _enableAfterSettings = _accountGeneration;
    try {
      if (await _local.openAppNotificationSettings() == false) {
        _enableAfterSettings = null;
      }
    } catch (_) {
      _enableAfterSettings = null;
      rethrow;
    }
  }

  Future<void> _register() async {
    final messaging = _messaging;
    final userId = _userId;
    final generation = _accountGeneration;
    if (messaging == null || !_wantsPush || !_permissionGranted) return;
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        for (var attempt = 0; attempt < 10; attempt++) {
          if (await messaging.getAPNSToken() != null) break;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
        if (await messaging.getAPNSToken() == null) {
          _scheduleRegistrationRetry();
          return;
        }
      }
      // The backend currently identifies devices by FCM registration token.
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (_userId != userId || _accountGeneration != generation) return;
      if (token == null) {
        _scheduleRegistrationRetry();
      } else {
        await _onToken(token);
      }
    } catch (error) {
      _logPushFailure('FCM token', error);
      _scheduleRegistrationRetry();
    }
  }

  Future<void> synchronizeAfterReconnect() async {
    if (_userId == null) return;
    try {
      if (_wantsPush) {
        await refreshPermission();
        await _register();
      }
      await _retryPendingRevoke();
    } catch (_) {
      // Resume and token refresh provide later retry opportunities.
    }
  }

  Future<void> _resumeAfterSettings(int generation) async {
    await refreshPermission();
    if (_disposed || _accountGeneration != generation) return;
    if (_permissionGranted && !_wantsPush) {
      await setEnabled(true);
    } else {
      await synchronizeAfterReconnect();
    }
  }

  Future<void> _onToken(String token) async {
    final userId = _userId;
    if (userId == null) return;
    final generation = _accountGeneration;
    _token = token;
    _notify();
    final operation = _tokenOperation.then(
      (_) => _registerToken(token, userId, generation),
    );
    _tokenOperation = operation.catchError((Object _) {});
    await operation;
  }

  Future<void> _registerToken(
    String token,
    String userId,
    int generation,
  ) async {
    if (_userId != userId ||
        _accountGeneration != generation ||
        _token != token ||
        !_wantsPush ||
        !_permissionGranted) {
      return;
    }
    if (_deviceId != null &&
        _registeredToken == token &&
        _lastRegisteredAt != null &&
        DateTime.now().difference(_lastRegisteredAt!) <
            const Duration(days: 28)) {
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
          _accountGeneration == generation &&
          _token == token &&
          _wantsPush &&
          _permissionGranted) {
        final oldDeviceId =
            _deviceId ?? _preferences?.getString(_deviceKey(userId));
        _deviceId = deviceId;
        _registeredToken = token;
        _lastRegisteredAt = DateTime.now();
        _clearRegistrationRetry();
        if (_preferences?.getString(_pendingRevokeKey(userId)) == deviceId) {
          await _preferences?.remove(_pendingRevokeKey(userId));
        }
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
          _accountGeneration == generation &&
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
            await _registerToken(replacement, userId, generation);
          } else {
            _scheduleRegistrationRetry();
          }
        } catch (recoveryError) {
          _logPushFailure('FCM token recovery', recoveryError);
          _scheduleRegistrationRetry();
        } finally {
          _recoveringConflict = false;
        }
      } else {
        _scheduleRegistrationRetry();
      }
      _logPushFailure('device registration', error);
    } catch (error) {
      _logPushFailure('device registration', error);
      _scheduleRegistrationRetry();
    }
  }

  void _scheduleRegistrationRetry() {
    if (_disposed ||
        !_wantsPush ||
        !_permissionGranted ||
        _registered ||
        _registrationRetry != null) {
      return;
    }
    const delays = [
      Duration(seconds: 3),
      Duration(seconds: 10),
      Duration(seconds: 30),
      Duration(minutes: 1),
    ];
    if (_registrationFailures >= delays.length) return;
    final delay = delays[_registrationFailures++];
    _registrationRetry = Timer(delay, () {
      _registrationRetry = null;
      if (!_disposed && _wantsPush) unawaited(synchronizeAfterReconnect());
    });
  }

  void _clearRegistrationRetry() {
    _registrationRetry?.cancel();
    _registrationRetry = null;
    _registrationFailures = 0;
  }

  void _logPushFailure(String stage, Object error) {
    final detail = switch (error) {
      DioException e => 'HTTP ${e.response?.statusCode ?? e.type.name}',
      FirebaseException e => e.code,
      PlatformException e => e.code,
      _ => error.runtimeType.toString(),
    };
    debugPrint('Push $stage failed: $detail');
  }

  Future<void> _revokeAndUnregister({
    String? previousDeviceId,
    String? previousUserId,
  }) async {
    _clearRegistrationRetry();
    final accountId = previousUserId ?? _userId;
    final deviceId =
        previousDeviceId ??
        _deviceId ??
        (accountId == null
            ? null
            : _preferences?.getString(_deviceKey(accountId)));
    _deviceId = null;
    _registeredToken = null;
    _lastRegisteredAt = null;
    if (deviceId != null) {
      var retryRevocation = false;
      try {
        await _repository.revokeDevice(deviceId);
      } catch (error) {
        if (error is! DioException || error.response?.statusCode != 404) {
          _logPushFailure('device revocation', error);
          retryRevocation = true;
        }
      }
      if (accountId != null) {
        try {
          if (retryRevocation) {
            await _preferences?.setString(
              _pendingRevokeKey(accountId),
              deviceId,
            );
          } else {
            await _preferences?.remove(_pendingRevokeKey(accountId));
          }
        } catch (_) {
          // Local token deletion still protects this installation.
        }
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

  Future<void> _retryPendingRevoke() async {
    final userId = _userId;
    if (userId == null) return;
    final key = _pendingRevokeKey(userId);
    final deviceId = _preferences?.getString(key);
    if (deviceId == null) return;
    if (_wantsPush) {
      if (_deviceId == null) return;
      if (_deviceId == deviceId) {
        await _preferences?.remove(key);
        return;
      }
    }
    try {
      await _repository.revokeDevice(deviceId);
      if (_userId == userId && _preferences?.getString(key) == deviceId) {
        await _preferences?.remove(key);
      }
    } catch (error) {
      if (error is DioException && error.response?.statusCode == 404) {
        await _preferences?.remove(key);
      } else {
        _logPushFailure('pending device revocation', error);
      }
    }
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
    if (_targetUserId == next) {
      _openPendingTap();
      return;
    }
    _targetUserId = next;
    final generation = ++_accountGeneration;
    final previousUserId = _userId;
    final previousDeviceId = _deviceId;
    // Keep the account unset until the previous device and FCM token are
    // cleaned up. Otherwise cleanup can delete the new account's token.
    _userId = null;
    _deviceId = null;
    _registeredToken = null;
    _lastRegisteredAt = null;
    _notify();
    final operation = _accountTransition.then((_) async {
      if (previousUserId != null) {
        await _tokenOperation;
        await _revokeAndUnregister(
          previousDeviceId: previousDeviceId,
          previousUserId: previousUserId,
        );
      }
      if (_disposed || generation != _accountGeneration) return;
      _userId = next;
      _notify();
      await synchronizeAfterReconnect();
      _openPendingTap();
    });
    _accountTransition = operation.catchError((Object error) {
      _logPushFailure('account transition', error);
    });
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
    try {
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
    } catch (error) {
      _logPushFailure('foreground notification', error);
    }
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
    if (data['type'] == 'contextual_reminder') {
      final agency = _gate.state == SessionState.agency;
      final path = reminderNotificationPath(
        agency ? 'agency' : 'traveler',
        data,
      );
      if (path == '/agency/billing' &&
          router.routerDelegate.currentConfiguration.isNotEmpty &&
          router.state.uri.path == path) {
        // Keep the route that opened Billing when a renewal alert is tapped again.
        return;
      }
      router.go(path ?? (agency ? '/agency' : '/traveler'));
      return;
    }
    if (_gate.state == SessionState.agency) {
      router.go(
        data['type'] == 'agency_plan_expired'
            ? '/agency/billing'
            : reservationId != null
            ? '/agency/reservations/$reservationId'
            : tripId != null
            ? '/agency/trips/$tripId'
            : '/agency/alerts',
      );
    } else if (data['type'] == 'trip_discovery') {
      router.go('/traveler');
    } else if (data['type'] == 'trip_memories' && tripId != null) {
      router.go('/traveler/trips/$tripId/memories');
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
    if (state == AppLifecycleState.resumed && _userId != null) {
      final pending = _enableAfterSettings;
      _enableAfterSettings = null;
      if (pending != null && pending == _accountGeneration) {
        unawaited(_resumeAfterSettings(pending));
      } else {
        unawaited(synchronizeAfterReconnect());
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _clearRegistrationRetry();
    _gate.removeListener(_sessionChanged);
    WidgetsBinding.instance.removeObserver(this);
    _tokenRefresh?.cancel();
    _foreground?.cancel();
    _opened?.cancel();
    super.dispose();
  }
}
