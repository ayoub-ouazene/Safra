import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/theme/safra_theme.dart';
import '../core/network/connectivity_service.dart';
import '../core/storage/offline_cache_service.dart';
import '../core/widgets/offline_banner.dart';
import '../core/widgets/feedback/async_state_widgets.dart';
import '../providers/offline_cache_providers.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n.dart';
import '../features/notifications/push_controller.dart';
import 'app_router.dart';
import 'locale_controller.dart';
import 'session_gate.dart';

export 'session_gate.dart' show sessionGateProvider;

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = buildAppRouter(ref.watch(sessionGateProvider));
  ref.onDispose(router.dispose);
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
  int _seenRestorations = 0;
  int _seenRefreshRequests = 0;
  String? _lastUser;
  bool _syncRunning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _connection = ref.read(connectivityServiceProvider);
      _cache = ref.read(offlineCacheProvider);
      _gate = ref.read(sessionGateProvider);
      _seenRestorations = _connection!.restorations;
      _seenRefreshRequests = _connection!.refreshRequests;
      _lastUser = _gate!.userId;
      _connection!.addListener(_connectionChanged);
      _gate!.addListener(_sessionChanged);
    });
  }

  void _connectionChanged() {
    final connection = _connection;
    if (connection == null ||
        connection.refreshRequests <= _seenRefreshRequests) {
      return;
    }
    final recovered = connection.restorations > _seenRestorations;
    _seenRestorations = connection.restorations;
    _seenRefreshRequests = connection.refreshRequests;
    if (_syncRunning) return;
    unawaited(_synchronizeAfterRestore(showMessage: recovered));
  }

  Future<void> _synchronizeAfterRestore({bool showMessage = true}) async {
    if (_syncRunning) return;
    _syncRunning = true;
    final connection = _connection!;
    try {
      if (mounted) {
        connection.setSynchronizing(true);
        await _gate!.check(keepCurrentState: true);
        if (!mounted) return;
        final authenticated =
            _gate!.state == SessionState.traveler ||
            _gate!.state == SessionState.agency;
        final refreshed = authenticated
            ? await _cache!.synchronizeObserved()
            : 0;
        if (!mounted) return;
        if (authenticated) {
          await ref.read(pushControllerProvider).synchronizeAfterReconnect();
        }
        if (!mounted) return;
        connection.setSynchronizing(false);
        ref.read(cacheRevisionProvider.notifier).state++;
        if (connection.showingSavedData || !showMessage) return;
        _messengerKey.currentState?.showSnackBar(
          refreshed > 0
              ? SafraFeedback.success(
                  "You're back online. Information updated.",
                )
              : SafraFeedback.info("You're back online."),
        );
      }
    } catch (_) {
      // Keep saved information available if revalidation or push setup fails.
    } finally {
      _syncRunning = false;
      if (mounted) connection.setSynchronizing(false);
    }
  }

  void _sessionChanged() {
    final gate = _gate!;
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
    try {
      await _cache?.clearAccount(accountId);
    } catch (_) {
      // Account-scoped keys still prevent another user from reading this cache.
    }
    if (mounted) ref.read(cacheRevisionProvider.notifier).state++;
  }

  @override
  void dispose() {
    _connection?.removeListener(_connectionChanged);
    _gate?.removeListener(_sessionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connection = ref.watch(connectivityServiceProvider);
    final router = ref.watch(appRouterProvider);
    ref.read(pushControllerProvider).attachRouter(router);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.uiSafra,
      theme: buildSafraTheme(),
      locale: ref.watch(localeControllerProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      scaffoldMessengerKey: _messengerKey,
      builder: (context, child) => ListenableBuilder(
        listenable: connection,
        builder: (context, _) {
          final visible =
              connection.status == SafraConnection.offline ||
              connection.status == SafraConnection.backendUnavailable ||
              connection.status == SafraConnection.syncing;
          return Column(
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
          );
        },
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
