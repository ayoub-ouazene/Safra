import 'dart:async';

import '../features/trip_location/location_sharing.dart';

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/theme/safra_theme.dart';
import '../core/network/connectivity_service.dart';
import '../core/storage/offline_cache_service.dart';
import '../core/widgets/offline_banner.dart';
import '../providers/offline_cache_providers.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n.dart';
import '../features/notifications/push_controller.dart';
import '../features/auth/pending_registration_controller.dart';
import '../features/auth/password_recovery_app_links.dart';
import '../features/trip_details/trip_app_links.dart';
import '../features/agency/billing/billing_app_links.dart';
import '../features/agency/checkin/offline_checkin.dart';
import '../features/reminders/reminder_host.dart';
import '../features/reminders/reminder_service.dart';
import 'app_router.dart';
import 'locale_controller.dart';
import 'session_gate.dart';
import 'startup_splash.dart';

export 'session_gate.dart' show sessionGateProvider;

final appRouterProvider = Provider<GoRouter>((ref) {
  final pending = ref.read(pendingRegistrationProvider.notifier);
  final resume = ValueNotifier(
    ref.read(pendingRegistrationProvider).resumeRoute,
  );
  ref.listen(
    pendingRegistrationProvider,
    (_, next) => resume.value = next.resumeRoute,
  );
  final router = buildAppRouter(
    ref.watch(sessionGateProvider),
    navigatorKey: ref.watch(reminderNavigatorKeyProvider),
    observers: [ref.watch(reminderNavigationObserverProvider)],
    resumeRegistration: resume,
    onLeaveVerification: pending.leaveVerification,
    onLeaveRegistrationForm: pending.leaveRegistrationForm,
  );
  unawaited(Future<void>.microtask(pending.restore));
  ref.onDispose(() {
    router.dispose();
    resume.dispose();
  });
  return router;
});

class SafraApp extends ConsumerStatefulWidget {
  const SafraApp({super.key});

  @override
  ConsumerState<SafraApp> createState() => _SafraAppState();
}

class _SafraAppState extends ConsumerState<SafraApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  ConnectivityService? _connection;
  OfflineCacheService? _cache;
  SessionGate? _gate;
  PasswordRecoveryAppLinks? _recoveryAppLinks;
  TripAppLinks? _tripAppLinks;
  BillingAppLinks? _billingAppLinks;
  int _seenRefreshRequests = 0;
  String? _lastUser;
  bool _syncRunning = false;
  bool _checkinOnline = false;
  bool _splashComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _connection = ref.read(connectivityServiceProvider);
      _cache = ref.read(offlineCacheProvider);
      _gate = ref.read(sessionGateProvider);
      _seenRefreshRequests = _connection!.refreshRequests;
      _lastUser = _gate!.userId;
      ref.read(localeControllerProvider.notifier).selectAccount(_lastUser);
      _connection!.addListener(_connectionChanged);
      _gate!.addListener(_sessionChanged);
      _connectionChanged();
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        _recoveryAppLinks = PasswordRecoveryAppLinks(
          ref.read(appRouterProvider),
          _gate!,
        )..start();
        _tripAppLinks = TripAppLinks(ref.read(appRouterProvider), _gate!)
          ..start();
        _billingAppLinks = BillingAppLinks(ref.read(appRouterProvider), _gate!)
          ..start();
      }
    });
  }

  void _connectionChanged() {
    final connection = _connection;
    if (connection == null) return;
    final online =
        connection.status == SafraConnection.online ||
        connection.status == SafraConnection.syncing;
    if (online && !_checkinOnline) unawaited(_synchronizeCheckin());
    _checkinOnline = online;
    if (connection.refreshRequests <= _seenRefreshRequests) {
      return;
    }
    _seenRefreshRequests = connection.refreshRequests;
    if (_syncRunning) return;
    unawaited(_synchronizeAfterRestore());
  }

  Future<void> _synchronizeCheckin() async {
    if (!mounted || _gate?.state != SessionState.agency) return;
    try {
      await ref.read(offlineCheckinProvider).synchronize();
    } catch (_) {
      // The check-in page can retry operations still in the outbox.
    }
  }

  Future<void> _synchronizeAfterRestore() async {
    if (_syncRunning) return;
    _syncRunning = true;
    try {
      if (mounted) {
        await _gate!.check(keepCurrentState: true);
        if (!mounted) return;
        final authenticated =
            _gate!.state == SessionState.traveler ||
            _gate!.state == SessionState.agency;
        await _synchronizeCheckin();
        if (!mounted) return;
        if (authenticated) await _cache!.synchronizeObserved();
        if (!mounted) return;
        if (authenticated) {
          await ref.read(pushControllerProvider).synchronizeAfterReconnect();
        }
        if (!mounted) return;
        ref.read(cacheRevisionProvider.notifier).state++;
      }
    } catch (_) {
      // Keep saved information available if revalidation or push setup fails.
    } finally {
      _syncRunning = false;
    }
  }

  void _sessionChanged() {
    final gate = _gate!;
    if (gate.userId != null || gate.state == SessionState.guest) {
      ref.read(localeControllerProvider.notifier).selectAccount(gate.userId);
    }
    if (gate.state == SessionState.agency) unawaited(_synchronizeCheckin());
    if (gate.userId != null) {
      if (_lastUser != null && _lastUser != gate.userId) {
        unawaited(_clearPreviousAccount(_lastUser!));
      }
      _lastUser = gate.userId;
    } else if (gate.state == SessionState.guest && _lastUser != null) {
      final previous = _lastUser!;
      _lastUser = null;
      unawaited(_clearPreviousAccount(previous));
    }
  }

  Future<void> _clearPreviousAccount(String accountId) async {
    unawaited(stopTripSharing());
    try {
      await _cache?.clearAccount(accountId);
    } catch (_) {
      // Account-scoped keys still prevent another user from reading this cache.
    }
    if (mounted) ref.read(cacheRevisionProvider.notifier).state++;
  }

  @override
  void dispose() {
    _recoveryAppLinks?.dispose();
    _tripAppLinks?.dispose();
    _billingAppLinks?.dispose();
    _connection?.removeListener(_connectionChanged);
    _gate?.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connection = ref.watch(connectivityServiceProvider);
    final gate = ref.watch(sessionGateProvider);
    final contentReady = ref.watch(startupContentReadyProvider);
    final routeReady = ref.watch(startupRouteReadyProvider);
    final router = ref.watch(appRouterProvider);
    ref.read(pushControllerProvider).attachRouter(router);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.uiSafra,
      theme: buildSafraTheme(),
      locale: ref.watch(localeControllerProvider),
      supportedLocales: supportedAppLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      scaffoldMessengerKey: _messengerKey,
      builder: (context, child) => ListenableBuilder(
        listenable: Listenable.merge([
          connection,
          gate,
          router.routeInformationProvider,
        ]),
        builder: (context, _) {
          final visible =
              connection.status == SafraConnection.offline ||
              connection.status == SafraConnection.backendUnavailable;
          final path = router.routeInformationProvider.value.uri.path;
          final landing = path == '/traveler' || path == '/agency';
          final notificationDestination =
              path == '/traveler/trip-details' ||
              RegExp(r'^/traveler/reservations/[^/]+$').hasMatch(path) ||
              RegExp(r'^/traveler/reservations/[^/]+/ticket$').hasMatch(path) ||
              RegExp(r'^/traveler/trips/[^/]+/memories$').hasMatch(path) ||
              RegExp(r'^/traveler/trips/[^/]+/announcements/[^/]+$')
                  .hasMatch(path) ||
              RegExp(r'^/agency/reservations/[^/]+$').hasMatch(path) ||
              RegExp(r'^/agency/trips/[^/]+$').hasMatch(path) ||
              RegExp(r'^/agency/trips/[^/]+/(check-in|memories)$')
                  .hasMatch(path) ||
              path == '/agency/alerts';
          final ready = switch (gate.state) {
            SessionState.checking => false,
            SessionState.guest || SessionState.unavailable => true,
            _ =>
              landing
                  ? contentReady
                  : notificationDestination
                  ? routeReady == path
                  : true,
          };
          return ReminderHost(
            router: router,
            ready: _splashComplete,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  children: [
                    if (visible) SafraOfflineBanner(status: connection.status),
                    Expanded(
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: visible,
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
                if (!_splashComplete)
                  StartupSplash(
                    ready: ready,
                    onComplete: () {
                      if (mounted) setState(() => _splashComplete = true);
                    },
                  ),
              ],
            ),
          );
        },
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
