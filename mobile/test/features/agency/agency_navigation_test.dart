import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/locale_controller.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/welcome/welcome_page.dart';

import '../../support/session_backend.dart';
import '../../support/offline_test_overrides.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final role in [null, 'traveler', 'agency_owner']) {
    testWidgets(
      'profile deep link is protected on startup and logout ($role)',
      (tester) async {
        final backend = SessionBackend(
          (request) => switch (request.path) {
            '/auth/session' => (
              200,
              {
                'account_type': role,
                'account_status': 'active',
                'user_id': 'user',
              },
            ),
            '/auth/logout' => (204, null),
            '/agency/me' => (
              200,
              {
                'agency_id': 'profile',
                'agency_name': 'Test',
                'contact_phone_e164': '',
                'verification_status': 'unverified',
              },
            ),
            _ => (404, null),
          },
          stored: role == null
              ? {}
              : {
                  'safra.access_token': 'access',
                  'safra.refresh_token': 'refresh',
                },
        );
        final container = ProviderContainer(
          overrides: [
            apiClientProvider.overrideWithValue(backend.client),
            ...offlineTestOverrides(),
          ],
        );
        final gate = container.read(sessionGateProvider);
        final router = buildAppRouter(gate, initialLocation: '/agency/profile');
        addTearDown(() {
          router.dispose();
          container.dispose();
          backend.client.close();
        });
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: BlocProvider(
              create: (_) => LocaleController(null),
              child: MaterialApp.router(routerConfig: router),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (role == 'agency_owner') {
          expect(find.byType(AgencyProfilePage), findsOneWidget);
          expect(
            backend.requests
                .where((r) => r.path == '/agency/me')
                .single
                .headers['Authorization'],
            'Bearer access',
          );
          await tester.scrollUntilVisible(
            find.text('Log Out'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(find.text('Log Out'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Log out'));
          await tester.pumpAndSettle();
          expect(
            backend.requests.where((r) => r.path == '/auth/logout').single.data,
            {'refresh_token': 'refresh'},
          );
          expect(await backend.client.hasStoredSession(), isFalse);
          router.go('/agency/trips/new');
          await tester.pumpAndSettle();
        } else {
          expect(
            backend.requests.where((r) => r.path.startsWith('/agency')),
            isEmpty,
          );
          expect(await backend.client.hasStoredSession(), role != null);
        }
        expect(find.byType(WelcomePage), findsOneWidget);
        expect(router.routerDelegate.currentConfiguration.uri.path, '/');
      },
    );
  }

  testWidgets(
    'unavailable session waits for verification and expiration closes the active screen',
    (tester) async {
      var online = false;
      var expired = false;
      final backend = SessionBackend(
        (request) {
          if (!online) return (503, {});
          if (expired) return (401, {});
          if (request.path == '/auth/session') {
            return (
              200,
              {
                'account_type': 'agency_owner',
                'account_status': 'active',
                'user_id': 'owner',
              },
            );
          }
          if (request.path == '/agency/me') {
            return (
              200,
              {
                'agency_id': 'profile',
                'agency_name': 'Test',
                'contact_phone_e164': '',
                'verification_status': 'unverified',
              },
            );
          }
          return (200, []);
        },
        stored: {
          'safra.access_token': 'access',
          'safra.refresh_token': 'refresh',
        },
      );
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(backend.client),
          ...offlineTestOverrides(),
        ],
      );
      final router = buildAppRouter(
        container.read(sessionGateProvider),
        initialLocation: '/agency',
      );
      addTearDown(() {
        router.dispose();
        container.dispose();
        backend.client.close();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AgencyDashboardPage), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
      expect(await backend.client.hasStoredSession(), isTrue);
      online = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(AgencyDashboardPage), findsOneWidget);
      expired = true;
      final denied = expectLater(
        backend.client.get('/agency/me'),
        throwsA(isA<ApiException>()),
      );
      await tester.pumpAndSettle();
      await denied;
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(await backend.client.hasStoredSession(), isFalse);
    },
  );

  test('registers the Agency routes with GoRouter', () {
    final backend = SessionBackend((_) => (401, null));
    final gate = SessionGate(backend.client, AuthRepository(backend.client));
    final router = buildAppRouter(gate);
    addTearDown(() async {
      router.dispose();
      await gate.close();
      backend.client.close();
    });
    final paths = router.configuration.routes
        .whereType<GoRoute>()
        .map((route) => route.path)
        .toSet();

    expect(
      paths,
      containsAll(<String>{
        '/agency',
        '/agency/trips',
        '/agency/trips/new',
        '/agency/profile',
        '/agency/alerts',
        '/agency/trips/:tripId/requests',
        '/agency/trips/:tripId/form',
        '/agency/trips/:tripId/participants',
        '/agency/trips/:tripId/waiting-list',
        '/agency/trips/:tripId/announcements',
        '/agency/trips/:tripId/media',
      }),
    );
  });
}
