import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
import '../features/auth/auth_cubit.dart';
import '../features/agency/agency_catalog_cubit.dart';
import '../features/profile/profile_cubit.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/trips_repository.dart';
import '../data/repositories/reservations_repository.dart';
import '../providers/api_providers.dart'
    show
        profileRepositoryProvider,
        tripsRepositoryProvider,
        reservationsRepositoryProvider;
import '../features/reservations/reservations_cubit.dart';
import 'app_router.dart';
import 'locale_controller.dart';
import 'session_gate.dart';

export 'session_gate.dart' show sessionGateProvider;

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = buildAppRouter(ref.watch(sessionGateProvider));
  ref.onDispose(router.dispose);
  return router;
});

class SafraApp extends ConsumerWidget {
  const SafraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<ProfileRepository>(
        create: (_) => ref.read(profileRepositoryProvider),
      ),
      RepositoryProvider<TripsRepository>(
        create: (_) => ref.read(tripsRepositoryProvider),
      ),
      RepositoryProvider<ReservationsRepository>(
        create: (_) => ref.read(reservationsRepositoryProvider),
      ),
    ],
    child: Builder(
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                LocaleController(ref.read(sharedPreferencesProvider)),
          ),
          BlocProvider(
            create: (_) => AuthCubit(ref.read(authRepositoryProvider)),
          ),
          BlocProvider(create: (_) => AgencyCatalogCubit()..load()),
          BlocProvider(
            create: (_) => ProfileCubit(context.read<ProfileRepository>()),
          ),
          BlocProvider(
            create: (_) =>
                ReservationsCubit(context.read<ReservationsRepository>()),
          ),
        ],
        child: const _SafraAppContent(),
      ),
    ),
  );
}

class _SafraAppContent extends ConsumerStatefulWidget {
  const _SafraAppContent();

  @override
  ConsumerState<_SafraAppContent> createState() => _SafraAppState();
}

class _SafraAppState extends ConsumerState<_SafraAppContent> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  ConnectivityService? _connection;
  StreamSubscription<ConnectivitySnapshot>? _connectionChanges;
  OfflineCacheService? _cache;
  SessionGate? _gate;
  StreamSubscription<SessionSnapshot>? _sessionChanges;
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
      _seenRefreshRequests = _connection!.refreshRequests;
      _lastUser = _gate!.userId;
      _connectionChanges = _connection!.stream.listen(
        (_) => _connectionChanged(),
      );
      _sessionChanges = _gate!.stream.listen((_) => _sessionChanged());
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
    if (gate.userId != null) {
      if (_lastUser != null && _lastUser != gate.userId) {
        unawaited(_clearPreviousAccount(_lastUser!));
        context.read<ProfileCubit>().reset();
        context.read<ReservationsCubit>().reset();
      }
      _lastUser = gate.userId;
    } else if (gate.status == SessionState.guest && _lastUser != null) {
      final previous = _lastUser!;
      _lastUser = null;
      context.read<ProfileCubit>().reset();
      context.read<ReservationsCubit>().reset();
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
    final connectionSubscription = _connectionChanges;
    if (connectionSubscription != null) {
      unawaited(connectionSubscription.cancel());
    }
    final subscription = _sessionChanges;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connection = ref.watch(connectivityServiceProvider);
    final router = ref.watch(appRouterProvider);
    ref.read(pushControllerProvider).attachRouter(router);
    return BlocBuilder<LocaleController, Locale?>(
      builder: (context, locale) => MaterialApp.router(
        onGenerateTitle: (context) => context.l10n.uiSafra,
        theme: buildSafraTheme(),
        locale: locale,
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
          listenable: connection.refreshListenable,
          builder: (context, _) {
            final status = connection.status;
            final visible =
                status == SafraConnection.offline ||
                status == SafraConnection.backendUnavailable;
            return Column(
              children: [
                if (visible) SafraOfflineBanner(status: status),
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
      ),
    );
  }
}
