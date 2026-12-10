import 'package:mobile/providers/api_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/trips_repository.dart';
import 'package:mobile/features/auth/auth_cubit.dart';
import 'package:drift/native.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/providers/offline_cache_providers.dart';

void main() {
  Widget testApp(Widget app) {
    final cache = LocalCacheDatabase(NativeDatabase.memory());
    final connection = ConnectivityService(
      initialStatus: SafraConnection.online,
    );
    addTearDown(cache.close);
    addTearDown(connection.close);
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            handler.resolve(
              Response(
                requestOptions: request,
                data: request.path == '/trips'
                    ? {
                        'items': [],
                        'total': 0,
                        'offset': 0,
                        'limit': 20,
                        'has_more': false,
                      }
                    : [],
              ),
            );
          },
        ),
      );
    addTearDown(dio.close);
    return ProviderScope(
      overrides: [
        dioProvider.overrideWithValue(dio),
        localCacheDatabaseProvider.overrideWithValue(cache),
        connectivityServiceProvider.overrideWithValue(connection),
      ],
      child: RepositoryProvider<TripsRepository>.value(
        value: TripsRepository(dio),
        child: BlocProvider(
          create: (_) => AuthCubit(AuthRepository(Dio())),
          child: app,
        ),
      ),
    );
  }

  SessionGate gate(SessionState state) {
    final tokens = TokenStorage(const FlutterSecureStorage());
    return SessionGate(
      tokens,
      AuthRepository(Dio(), tokens),
      checkOnStart: false,
    )..setStateForTest(state);
  }

  testWidgets('guest is redirected from every traveler page to login', (
    tester,
  ) async {
    final session = gate(SessionState.guest);
    final router = buildAppRouter(session);
    addTearDown(() async {
      router.dispose();
      await session.close();
    });
    await tester.pumpWidget(testApp(MaterialApp.router(routerConfig: router)));
    for (final path in [
      '/traveler',
      '/traveler/filters',
      '/traveler/trip-details?trip_id=trip',
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/login');
    }
  });

  testWidgets('logout leaves a protected page for sign-in', (tester) async {
    final session = gate(SessionState.traveler);
    final router = buildAppRouter(session);
    addTearDown(() async {
      router.dispose();
      await session.close();
    });
    await tester.pumpWidget(testApp(MaterialApp.router(routerConfig: router)));
    await tester.pumpAndSettle();
    session.signedOut();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets(
    'server outage retains guarded session; active traveler may enter',
    (tester) async {
      final session = gate(SessionState.unavailable);
      final router = buildAppRouter(session);
      addTearDown(() async {
        router.dispose();
        await session.close();
      });
      await tester.pumpWidget(
        testApp(MaterialApp.router(routerConfig: router)),
      );
      router.go('/traveler');
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/session');
      session.setStateForTest(SessionState.traveler);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/traveler');
    },
  );
}
