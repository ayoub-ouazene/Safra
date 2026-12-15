import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/network/connectivity_service.dart';
import '../core/storage/cache_changes.dart';
import '../core/storage/offline_cache_service.dart';
import '../core/theme/safra_theme.dart';
import '../core/widgets/offline_banner.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n.dart';
import 'dependencies.dart';
import 'locale_cubit.dart';
import 'session_cubit.dart';
import 'startup_splash.dart';

class SafraApp extends StatefulWidget {
  const SafraApp({super.key});

  @override
  State<SafraApp> createState() => _SafraAppState();
}

class _SafraAppState extends State<SafraApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  ConnectivityService? _connection;
  OfflineCacheService? _cache;
  SessionCubit? _gate;
  int _seenRefreshRequests = 0;
  String? _lastUser;
  bool _syncRunning = false;
  bool _splashComplete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _connection = context.read<AppServices>().connection;
      _cache = context.read<OfflineCacheService>();
      _gate = context.read<SessionCubit>();
      _seenRefreshRequests = _connection!.refreshRequests;
      _lastUser = _gate!.userId;
      _connection!.addListener(_connectionChanged);
    });
  }

  void _connectionChanged() {
    final connection = _connection;
    if (connection == null ||
        connection.refreshRequests <= _seenRefreshRequests) {
      return;
    }
    _seenRefreshRequests = connection.refreshRequests;
    if (_syncRunning) return;
    unawaited(_synchronizeAfterRestore());
  }

  Future<void> _synchronizeAfterRestore() async {
    if (_syncRunning) return;
    _syncRunning = true;
    try {
      if (mounted) {
        await _gate!.check(keepCurrentState: true);
        if (!mounted) return;
        final authenticated =
            _gate!.status == SessionState.traveler ||
            _gate!.status == SessionState.agency;
        if (authenticated) await _cache!.synchronizeObserved();
        if (!mounted) return;
        if (authenticated) {
          await context.read<AppServices>().push.synchronizeAfterReconnect();
        }
        if (!mounted) return;
        context.read<CacheChanges>().saved();
      }
    } catch (_) {
      // Keep saved information available if revalidation or push setup fails.
    } finally {
      _syncRunning = false;
    }
  }

  void _sessionChanged(BuildContext context, SessionSnapshot gate) {
    if (gate.userId != null) {
      if (_lastUser != null && _lastUser != gate.userId) {
        unawaited(_clearPreviousAccount(_lastUser!));
      }
      _lastUser = gate.userId;
    } else if (gate.status == SessionState.guest && _lastUser != null) {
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
    if (mounted) context.read<CacheChanges>().saved();
  }

  @override
  void dispose() {
    _connection?.removeListener(_connectionChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connection = context.read<AppServices>().connection;
    final gate = context.read<SessionCubit>();
    final contentReady = context.watch<StartupCubit>().state.contentReady;
    final routeReady = context.watch<StartupCubit>().state.route;
    final router = context.read<AppServices>().router;
    context.read<AppServices>().push.attachRouter(router);
    return BlocListener<SessionCubit, SessionSnapshot>(
      listener: _sessionChanged,
      child: MaterialApp.router(
        onGenerateTitle: (context) => context.l10n.uiSafra,
        theme: buildSafraTheme(),
        locale: context.watch<LocaleCubit>().state,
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
            gate.refresh,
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
                RegExp(r'^/traveler/trips/[^/]+/announcements/[^/]+$')
                    .hasMatch(path) ||
                RegExp(r'^/agency/reservations/[^/]+$').hasMatch(path) ||
                RegExp(r'^/agency/trips/[^/]+$').hasMatch(path) ||
                path == '/agency/alerts';
            final ready = switch (gate.status) {
              SessionState.checking => false,
              SessionState.guest || SessionState.unavailable => true,
              _ =>
                landing
                    ? contentReady
                    : notificationDestination
                    ? routeReady == path
                    : true,
            };
            return Stack(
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
            );
          },
        ),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
