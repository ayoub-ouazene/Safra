import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/widgets/safra_bottom_bar.dart';
import 'package:mobile/core/widgets/safra_logo.dart';
import 'package:mobile/core/widgets/safra_page_header.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';

import '../../support/session_backend.dart';
import '../../support/offline_test_overrides.dart';
import '../../support/registration_responses.dart';
import '../../support/auth_animation.dart';
import '../../support/registration_owner_scan.dart';

void main() {
  for (final signup in [true, false]) {
    final operation = signup ? 'company registration' : 'agency login';
    testWidgets('$operation opens the portal only after owner verification', (
      tester,
    ) async {
      final verified = Completer<TestReply>();
      final path = signup ? '/auth/register/agency' : '/auth/login';
      final backend = SessionBackend((request) {
        if (request.path == path) {
          if (signup) {
            expect(request.data['city'], 'Oran');
            expect(request.data.containsKey('description'), isFalse);
            return (
              202,
              registrationResponse(role: 'agency_owner', started: true),
            );
          }
          return (200, registrationAuth('agency_owner'));
        }
        if (request.path == '/auth/registrations/registration/verify') {
          expect(
            request.headers['Authorization'],
            'Bearer fixture-continuation',
          );
          return (201, registrationAuth('agency_owner'));
        }
        expect(request.headers['Authorization'], 'Bearer issued');
        return switch (request.path) {
          '/auth/session' => verified.future,
          '/agency/me' => (
            200,
            {
              'agency_id': 'agency',
              'agency_name': 'Atlas',
              'contact_phone_e164': '+213555123456',
              'verification_status': 'unverified',
            },
          ),
          '/agency/trips' => (200, []),
          _ => (404, {}),
        };
      });
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(backend.client),
          ...offlineTestOverrides(),
        ],
      );
      addTearDown(() {
        container.dispose();
        backend.client.close();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SafraApp(),
        ),
      );
      await advanceAuthAnimations(tester);
      final router = container.read(appRouterProvider);
      router.go(signup ? '/register/agency' : '/login?from=%2Fagency%2Ftrips');
      await advanceAuthAnimations(tester);
      final fields = find.byType(TextFormField);
      final inputs = [
        if (signup) ...['Atlas', '+213555123456'],
        'portal@example.com',
        'fixture-only-password',
        if (signup) 'fixture-only-password',
      ];
      for (var i = 0; i < inputs.length; i++) {
        await tester.ensureVisible(fields.at(i));
        await tester.enterText(fields.at(i), inputs[i]);
      }
      final submit = find.widgetWithText(
        ElevatedButton,
        signup ? 'Continue to owner details' : 'Sign in',
      );
      if (signup) {
        final city = find.widgetWithText(TextFormField, 'City');
        await tester.ensureVisible(city);
        await tester.enterText(city, 'Oran');
        await tester.ensureVisible(fields.at(4));
        await tester.enterText(fields.at(4), 'different password');
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pump();
        expect(find.text('Passwords must match'), findsOneWidget);
        expect(backend.requests, isEmpty);
        await tester.ensureVisible(fields.at(4));
        await tester.enterText(fields.at(4), 'fixture-only-password');
      }
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      if (signup) {
        await completeTestOwnerScan(tester);
        final create = find.widgetWithText(ElevatedButton, 'Create agency account');
        await tester.ensureVisible(create);
        await tester.tap(create);
        await advanceAuthAnimations(tester);
        expect(backend.requests.map((r) => r.path), [path]);
        expect(container.read(sessionGateProvider).state, SessionState.guest);
        final otp = find.byKey(const ValueKey('registration-otp'));
        await tester.ensureVisible(otp);
        await tester.enterText(otp, '012345');
        await tester.pump();
        final verify = find.widgetWithText(ElevatedButton, 'Verify email');
        await tester.ensureVisible(verify);
        await tester.tap(verify);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }
      expect(backend.requests.map((r) => r.path), [
        path,
        if (signup) '/auth/registrations/registration/verify',
        '/auth/session',
      ]);
      expect(container.read(sessionGateProvider).userId, isNull);
      expect(find.byType(AgencyDashboardPage), findsNothing);
      expect(find.byType(AgencyTripsPage), findsNothing);
      verified.complete((
        200,
        {
          'user_id': 'owner',
          'account_type': 'agency_owner',
          'account_status': 'active',
        },
      ));
      await advanceAuthAnimations(tester);
      if (signup) {
        expect(find.text('Good morning, Atlas'), findsOneWidget);
        expect(
          backend.requests.where((r) => r.path == '/agency/me'),
          hasLength(1),
        );
        await tester.tap(find.text('Trips'));
        await advanceAuthAnimations(tester);
      }
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/agency/trips',
      );
      expect(
        find.text('No trips yet. Create your first trip.'),
        findsOneWidget,
      );
      expect(
        find.textContaining('An Agency session is required'),
        findsNothing,
      );
      expect(
        backend.requests.where((r) => r.path == '/agency/trips'),
        hasLength(1),
      );
      expect(container.read(sessionGateProvider).userId, 'owner');
      expect(
        find.descendant(
          of: find.byType(SafraPageHeader),
          matching: find.byType(SafraLogo),
        ),
        findsOneWidget,
      );
      expect(
        tester.getBottomLeft(find.byType(FloatingActionButton)).dy,
        lessThan(tester.getTopLeft(find.byType(SafraBottomBar)).dy),
      );
      await tester.tap(find.text('Home'));
      await advanceAuthAnimations(tester);
      expect(find.byType(AgencyDashboardPage), findsOneWidget);
    });
  }

  test(
    'cached profile follows the verified owner across logout and login',
    () async {
      var owner = 'first';
      final backend = SessionBackend(
        (request) => switch (request.path) {
          '/auth/session' => (
            200,
            {
              'user_id': owner,
              'account_type': 'agency_owner',
              'account_status': 'active',
            },
          ),
          '/agency/me' => (
            200,
            {
              'agency_id': owner,
              'agency_name': owner,
              'contact_phone_e164': '',
              'verification_status': 'unverified',
            },
          ),
          '/auth/logout' => (204, null),
          _ => (404, {}),
        },
      );
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(backend.client),
          ...offlineTestOverrides(),
        ],
      );
      final gate = container.read(sessionGateProvider);
      addTearDown(() {
        container.dispose();
        backend.client.close();
      });
      Future<void> establish() async {
        final verified = Completer<void>();
        void onChange() {
          if (gate.state == SessionState.agency) verified.complete();
        }

        gate.addListener(onChange);
        try {
          await backend.client.saveSession(
            accessToken: owner,
            refreshToken: 'refresh-$owner',
          );
          await verified.future;
        } finally {
          gate.removeListener(onChange);
        }
      }

      await establish();
      expect(
        (await container.read(agencyProfileProvider.future)).name,
        'first',
      );
      await backend.client.logout();
      expect(gate.state, SessionState.guest);
      expect(
        () => container.read(agencyRepositoryProvider),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'status',
            403,
          ),
        ),
      );
      owner = 'second';
      await establish();
      expect(
        (await container.read(agencyProfileProvider.future)).name,
        'second',
      );
      expect(
        backend.requests
            .where((r) => r.path == '/agency/me')
            .map((r) => r.headers['Authorization']),
        ['Bearer first', 'Bearer second'],
      );
    },
  );
}
