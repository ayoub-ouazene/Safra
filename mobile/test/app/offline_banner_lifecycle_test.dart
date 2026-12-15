import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_cubit.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:mobile/data/repositories/auth_repository.dart';

import '../support/test_services.dart';

class _Gate extends SessionCubit {
  _Gate(ApiClient client)
    : super(client, AuthRepository(client), checkOnStart: false);

  @override
  Future<void> check({bool keepCurrentState = false}) async {}
}

class _Cache extends OfflineCacheService {
  _Cache(LocalCacheDatabase database, ConnectivityService connection)
    : super(
        database: database,
        connection: connection,
        currentAccount: () => const OfflineAccount('traveler', 'traveler'),
        onUpdated: () {},
        onUnauthorized: () {},
      );
  final refreshed = Completer<int>();
  int calls = 0;
  @override
  Future<int> synchronizeObserved() {
    calls++;
    return refreshed.future;
  }
}

void main() {
  testWidgets(
    'app shows offline status and synchronizes quietly after reconnect',
    (tester) async {
      var interfaces = [ConnectivityResult.wifi];
      var reachable = true;
      final connection = ConnectivityService(
        initialStatus: SafraConnection.online,
        checkInterfaces: () async => interfaces,
        checkBackend: () async => reachable,
      );
      final client = ApiClient();
      final gate = _Gate(client)
        ..setStateForTest(SessionState.traveler, 'traveler');
      final db = LocalCacheDatabase(NativeDatabase.memory());
      final cache = _Cache(db, connection);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Cached screen')),
          ),
        ],
      );
      addTearDown(() async {
        router.dispose();
        gate.close();
        client.close();
        cache.dispose();
        connection.dispose();
        await db.close();
      });
      await tester.pumpWidget(
        testTree(
          services: TestServices(
            connectivityService: connection,
            apiClient: client,
            sessionGate: gate,
            offlineCache: cache,
            appRouter: router,
          ),
          child: const SafraApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("You're offline"), findsNothing);
      interfaces = [ConnectivityResult.none];
      await connection.check();
      await tester.pump();
      expect(find.text("You're offline"), findsOneWidget);
      expect(find.text('Cached screen'), findsOneWidget);
      interfaces = [ConnectivityResult.wifi];
      reachable = false;
      await connection.check();
      await tester.pump();
      expect(find.text("Safra can't connect right now"), findsOneWidget);
      reachable = true;
      await connection.check();
      await tester.pump();
      expect(find.text('Synchronizing your information...'), findsNothing);
      expect(find.text('Cached screen'), findsOneWidget);
      expect(cache.calls, 1);
      cache.refreshed.complete(1);
      await tester.pumpAndSettle();
      expect(find.text('Synchronizing your information...'), findsNothing);
      expect(find.text("You're offline"), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Cached screen'), findsOneWidget);
      expect(connection.status, SafraConnection.online);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
