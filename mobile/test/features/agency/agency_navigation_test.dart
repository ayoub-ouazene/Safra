import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/agency/billing/billing_app_links.dart';
import 'package:mobile/features/agency/billing/billing_page.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/welcome/welcome_page.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../../support/session_backend.dart';
import '../../support/offline_test_overrides.dart';

const _renewalAlert = {
  'id': 'renewal',
  'notification_type': 'contextual_reminder',
  'title': 'Your Safra Pro plan ends soon',
  'body': 'Review your plan in Billing.',
  'created_at': '2026-12-25T12:00:00Z',
  'data_json': {'campaign_id': 'agency_pro_expiry'},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final systemBack in [false, true]) {
    testWidgets(
      'agency Back keeps the caller and uses a parent for a deep link (system Back: $systemBack)',
      (tester) async {
        final backend = SessionBackend(
          (request) => switch (request.path) {
            '/auth/session' => (
              200,
              {
                'account_type': 'agency_owner',
                'account_status': 'active',
                'user_id': 'agency',
              },
            ),
            '/agency/trips' => (200, []),
            '/me/notifications' => (200, [_renewalAlert]),
            '/me/notifications/renewal/read' => (200, _renewalAlert),
            '/agency/me' => (
              200,
              {
                'agency_id': 'agency',
                'agency_name': 'Test agency',
                'contact_phone_e164': '+213555123456',
                'verification_status': 'unverified',
              },
            ),
            _ => (404, null),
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
        final gate = container.read(sessionGateProvider);
        final router = buildAppRouter(gate, initialLocation: '/agency/alerts');
        addTearDown(() {
          router.dispose();
          container.dispose();
          backend.client.close();
        });
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> back() async {
          if (systemBack) {
            await tester.binding.handlePopRoute();
          } else {
            await tester.tap(find.byIcon(Icons.arrow_back));
          }
          await tester.pumpAndSettle();
        }

        await tester.tap(find.text('Your Safra Pro plan ends soon'));
        await tester.pumpAndSettle();
        expect(find.byType(AgencyBillingPage), findsOneWidget);
        final billingLinks = BillingAppLinks(router, gate);
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          BillingAppLinks.channel,
          (_) async => {
            'link': 'https://safra.example/billing/return',
            'host': 'safra.example',
          },
        );
        addTearDown(() {
          billingLinks.dispose();
          messenger.setMockMethodCallHandler(BillingAppLinks.channel, null);
        });
        billingLinks.start();
        await tester.pumpAndSettle();
        await back();
        expect(find.byType(AgencyBillingPage), findsNothing);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/agency/alerts',
        );

        router.push('/agency/trips/trip');
        await tester.pumpAndSettle();
        expect(find.byType(AgencyTripManagementPage), findsOneWidget);
        await back();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/agency/alerts',
        );

        router.go('/agency/trips/trip');
        await tester.pumpAndSettle();
        await back();
        expect(find.byType(AgencyTripsPage), findsOneWidget);

        router.go('/agency/billing');
        await tester.pumpAndSettle();
        await back();
        expect(find.byType(AgencyProfilePage), findsOneWidget);
        await tester.tap(find.text('Change information'));
        await tester.pumpAndSettle();
        expect(router.canPop(), isTrue);
        await back();
        expect(find.byType(AgencyProfilePage), findsOneWidget);

        router.go('/agency/trips/trip/form/preview');
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          '/agency/trips/trip/form',
        );
        expect(
          tester
              .widget<AgencyFormBuilderPage>(find.byType(AgencyFormBuilderPage))
              .tripId,
          'trip',
        );
      },
    );
  }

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
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        if (role == 'agency_owner') await tester.pumpAndSettle();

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
          await Scrollable.ensureVisible(
            tester.element(find.text('Log Out')),
            alignment: .5,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Log Out'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Log out'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(
            backend.requests.where((r) => r.path == '/auth/logout').single.data,
            {'refresh_token': 'refresh'},
          );
          expect(await backend.client.hasStoredSession(), isFalse);
          router.go('/agency/trips/new');
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
        } else {
          expect(
            backend.requests.where((r) => r.path.startsWith('/agency')),
            isEmpty,
          );
          expect(await backend.client.hasStoredSession(), role != null);
        }
        for (
          var i = 0;
          i < 20 && find.byType(WelcomePage).evaluate().isEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 100));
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
      var finished = false;
      denied.then((_) => finished = true);
      for (var i = 0; i < 40 && !finished; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finished, isTrue);
      await denied;
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(await backend.client.hasStoredSession(), isFalse);
    },
  );

  test('registers the Agency routes with GoRouter', () {
    final backend = SessionBackend((_) => (401, null));
    final gate = SessionGate(backend.client, AuthRepository(backend.client));
    final router = buildAppRouter(gate);
    addTearDown(() {
      router.dispose();
      gate.dispose();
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
        '/agency/trips/:tripId/check-in',
        '/agency/trips/:tripId/waiting-list',
        '/agency/trips/:tripId/announcements',
        '/agency/trips/:tripId/media',
      }),
    );
  });
}
