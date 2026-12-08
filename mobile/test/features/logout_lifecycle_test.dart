import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/widgets/profile_logout_button.dart';
import 'package:mobile/data/repositories/auth_repository.dart';

import '../support/offline_test_overrides.dart';
import '../support/session_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final role in [SessionState.traveler, SessionState.agency]) {
    testWidgets('$role: successful 204 logout does not report an error', (
      tester,
    ) async {
      final logoutStarted = Completer<void>();
      final completeLogout = Completer<void>();
      final backend = SessionBackend(
        (request) async {
          if (request.path != '/auth/logout') {
            throw StateError('Unexpected request: ${request.path}');
          }
          expect(request.data, {'refresh_token': 'refresh'});
          expect(request.headers['Authorization'], isNull);
          logoutStarted.complete();
          await completeLogout.future;
          return (204, null);
        },
        stored: {
          'safra.access_token': 'access',
          'safra.refresh_token': 'refresh',
        },
      );
      final gate = SessionGate(
        backend.client,
        AuthRepository(backend.client),
        checkOnStart: false,
      )..setStateForTest(role);
      final container = ProviderContainer(overrides: [
        apiClientProvider.overrideWithValue(backend.client),
        sessionGateProvider.overrideWithValue(gate),
        ...offlineTestOverrides(),
      ]);
      addTearDown(() {
        container.dispose();
        gate.dispose();
        backend.client.close();
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: AnimatedBuilder(
              animation: gate,
              builder: (context, _) => Scaffold(
                body: gate.state == SessionState.guest
                    ? const Text('Welcome')
                    : const ProfileLogoutButton(),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(logoutStarted.isCompleted, isTrue);
      expect(find.text('Welcome'), findsOneWidget);
      completeLogout.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Could not finish server sign-out'), findsNothing);
      expect(await backend.client.hasStoredSession(), isFalse);
      expect(backend.requests.where((r) => r.path == '/auth/logout'), hasLength(1));
    });
  }

  testWidgets('a real server logout failure is reported after local cleanup', (
    tester,
  ) async {
    final backend = SessionBackend(
      (request) => (request.path == '/auth/logout' ? 503 : 404, {}),
      stored: {
        'safra.access_token': 'access',
        'safra.refresh_token': 'refresh',
      },
    );
    final gate = SessionGate(
      backend.client,
      AuthRepository(backend.client),
      checkOnStart: false,
    )..setStateForTest(SessionState.traveler);
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(backend.client),
      sessionGateProvider.overrideWithValue(gate),
      ...offlineTestOverrides(),
    ]);
    addTearDown(() {
      container.dispose();
      gate.dispose();
      backend.client.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: AnimatedBuilder(
            animation: gate,
            builder: (context, _) => Scaffold(
              body: gate.state == SessionState.guest
                  ? const Text('Welcome')
                  : const ProfileLogoutButton(),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.textContaining('Could not finish server sign-out'), findsOneWidget);
    expect(await backend.client.hasStoredSession(), isFalse);
  });

  testWidgets('offline logout clears local session without a server request', (
    tester,
  ) async {
    final backend = SessionBackend(
      (request) => throw StateError('Unexpected request: ${request.path}'),
      stored: {
        'safra.access_token': 'access',
        'safra.refresh_token': 'refresh',
      },
    );
    final gate = SessionGate(
      backend.client,
      AuthRepository(backend.client),
      checkOnStart: false,
    )..setStateForTest(SessionState.agency);
    final container = ProviderContainer(overrides: [
      apiClientProvider.overrideWithValue(backend.client),
      sessionGateProvider.overrideWithValue(gate),
      ...offlineTestOverrides(initialStatus: SafraConnection.offline),
    ]);
    addTearDown(() {
      container.dispose();
      gate.dispose();
      backend.client.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: AnimatedBuilder(
            animation: gate,
            builder: (context, _) => Scaffold(
              body: gate.state == SessionState.guest
                  ? const Text('Welcome')
                  : const ProfileLogoutButton(),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.textContaining('Could not finish server sign-out'), findsNothing);
    expect(backend.requests, isEmpty);
    expect(await backend.client.hasStoredSession(), isFalse);
  });
}
