import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/widgets/profile_logout_button.dart';
import 'package:mobile/core/widgets/push_setting_tile.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';
import 'package:mobile/features/notifications/push_controller.dart';
import 'package:mobile/providers/api_providers.dart';

import '../support/session_backend.dart';

class _PendingPushController extends PushController {
  _PendingPushController(SessionGate gate)
    : super(
        gate,
        NotificationsRepository(Dio()),
        null,
        (_, {includeNotifications = true}) {},
      );

  bool _selected = false;

  @override
  bool get available => true;

  @override
  bool get enabled => _selected;

  @override
  bool get registrationPending => _selected;

  @override
  Future<PushToggleResult> setEnabled(bool value) async {
    _selected = value;
    notifyListeners();
    return PushToggleResult.pending;
  }
}

void main() {
  testWidgets('logout does not show an error after the profile route closes', (
    tester,
  ) async {
    final backend = SessionBackend(
      (request) => request.path == '/auth/logout' ? (503, {}) : (200, {}),
      stored: const {
        'safra.access_token': 'access',
        'safra.refresh_token': 'refresh',
      },
    );
    final gate = SessionGate(
      backend.client,
      AuthRepository(backend.client),
      checkOnStart: false,
    )..setStateForTest(SessionState.traveler);
    final connection = ConnectivityService(
      initialStatus: SafraConnection.online,
    );
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(backend.client),
        sessionGateProvider.overrideWithValue(gate),
        connectivityServiceProvider.overrideWithValue(connection),
        notificationsRepositoryProvider.overrideWithValue(
          NotificationsRepository(Dio()),
        ),
      ],
    );
    final router = GoRouter(
      refreshListenable: gate.routerRefreshListenable,
      redirect: (_, state) =>
          gate.status == SessionState.guest && state.matchedLocation != '/login'
          ? '/login'
          : null,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              const Scaffold(body: Center(child: ProfileLogoutButton())),
        ),
        GoRoute(
          path: '/login',
          builder: (_, _) => const Scaffold(body: Text('Login screen')),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      container.dispose();
      await gate.close();
      await connection.close();
      backend.client.close();
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out').last);
    await tester.pumpAndSettle();

    expect(find.text('Login screen'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(await backend.client.hasStoredSession(), isFalse);
  });

  testWidgets('pending push setup is calm and does not expose an FCM token', (
    tester,
  ) async {
    final backend = SessionBackend((_) => (200, {}));
    final gate = SessionGate(
      backend.client,
      AuthRepository(backend.client),
      checkOnStart: false,
    );
    final push = _PendingPushController(gate);
    addTearDown(() {
      gate.close();
      backend.client.close();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [pushControllerProvider.overrideWith((ref) => push)],
        child: const MaterialApp(home: Scaffold(body: PushSettingTile())),
      ),
    );
    await tester.tap(find.text('Push notifications'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Setting up notifications'), findsOneWidget);
    expect(find.textContaining('Copy Firebase test token'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
  });
}
