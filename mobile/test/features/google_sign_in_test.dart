import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/features/agency/agency_catalogs.dart';
import 'package:mobile/features/auth/google_auth_service.dart';
import 'package:mobile/features/auth/account_type_page.dart';
import 'package:mobile/features/auth/auth_method_page.dart';
import 'package:mobile/features/auth/login_page.dart';
import 'package:mobile/features/profile/traveler_contact_fields.dart';

import '../support/offline_test_overrides.dart';
import '../support/auth_animation.dart';
import '../support/registration_owner_scan.dart';
import '../support/session_backend.dart';

class _Google extends GoogleAuthService {
  bool cancel = false;
  int clears = 0;

  @override
  Future<void> clearNativeSession() async => clears++;

  @override
  Future<GoogleSelection?> chooseAccount() async => cancel
      ? null
      : const GoogleSelection('test-uid', 'test@example.com', 'Test Traveler');

  @override
  Future<String> idToken(GoogleSelection selection) async {
    expect(selection.uid, 'test-uid');
    return 'firebase-token-placeholder';
  }
}

void main() {
  Future<void> tap(WidgetTester tester, String label) async {
    final button = find.text(label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await advanceAuthAnimations(tester);
  }

  Future<ProviderContainer> start(
    WidgetTester tester,
    SessionBackend backend,
    _Google google,
  ) async {
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(backend.client),
        googleAuthProvider.overrideWithValue(google),
        residenceWilayasProvider.overrideWith(
          (_) async => [
            const AgencyCatalogOption(code: '16', label: 'Algiers'),
          ],
        ),
        ...offlineTestOverrides(),
      ],
    );
    addTearDown(() {
      container.dispose();
      backend.client.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SafraApp()),
    );
    await advanceAuthAnimations(tester);
    return container;
  }

  testWidgets(
    'cancel is quiet and new Google users can switch roles without losing their identity',
    (tester) async {
      final google = _Google()..cancel = true;
      final backend = SessionBackend(
        (_) => (
          409,
          {
            'error': {
              'code': 'GOOGLE_REGISTRATION_REQUIRED',
              'message': 'Finish signup',
            },
          },
        ),
      );
      await start(tester, backend, google);
      await tap(tester, 'Sign in');
      await tap(tester, 'Continue with Google');
      expect(backend.requests, isEmpty);
      expect(find.text('Google sign-in could not be completed.'), findsNothing);
      google.cancel = false;
      await tap(tester, 'Continue with Google');
      expect(backend.requests.single.data, {
        'id_token': 'firebase-token-placeholder',
      });
      expect(find.byType(AccountTypePage), findsOneWidget);
      await tap(tester, 'Traveler');
      expect(find.text('Test'), findsOneWidget);
      expect(find.text('Traveler'), findsOneWidget);
      expect(find.text('test@example.com'), findsOneWidget);
      expect(find.text('Password'), findsNothing);
      await tester.pageBack();
      await advanceAuthAnimations(tester);
      await tap(tester, 'Travel agency');
      expect(find.text('test@example.com'), findsOneWidget);
      expect(find.text('Password'), findsNothing);
      expect(backend.requests, hasLength(1));
    },
  );

  for (final linking in [false, true]) {
    testWidgets(
      'Back during Google ${linking ? 'linking' : 'login'} discards the session',
      (tester) async {
        final response = Completer<TestReply>();
        final backend = SessionBackend(
          (request) => switch (request.path) {
            '/auth/google' when linking => (
              409,
              {
                'error': {'code': 'GOOGLE_LINK_REQUIRED', 'message': 'Link'},
              },
            ),
            '/auth/google' || '/auth/login' => response.future,
            '/auth/logout' => (204, null),
            _ => (404, {}),
          },
        );
        final google = _Google();
        final container = await start(tester, backend, google);
        await tap(tester, 'Sign in');
        final startupClears = google.clears;
        final exchangePath = linking ? '/auth/login' : '/auth/google';
        if (linking) {
          await tap(tester, 'Continue with Google');
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Password'),
            'fixture-only-password',
          );
          final submit = find.widgetWithText(ElevatedButton, 'Sign in');
          await tester.ensureVisible(submit);
          await tester.tap(submit);
        } else {
          await tester.tap(find.text('Continue with Google'));
        }
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump(const Duration(milliseconds: 20));
          if (backend.requests.any((request) => request.path == exchangePath)) {
            break;
          }
        }
        expect(
          backend.requests.map((request) => request.path),
          contains(exchangePath),
        );
        final back = find.byTooltip('Back');
        await tester.ensureVisible(back);
        await tester.tap(back);
        await advanceAuthAnimations(tester);
        response.complete((
          200,
          {
            'access_token': 'late-access',
            'refresh_token': 'late-refresh',
            'account_type': 'traveler',
            'expires_in': 900,
          },
        ));
        await advanceAuthAnimations(tester);
        expect(container.read(sessionGateProvider).state, SessionState.guest);
        expect(await backend.client.hasStoredSession(), isFalse);
        expect(backend.requests.last.path, '/auth/logout');
        expect(backend.requests.last.data, {'refresh_token': 'late-refresh'});
        expect(google.clears, startupClears + 1);
      },
    );
  }

  test(
    'old native cleanup runs before a new Google selection and cannot clear it',
    () async {
      final google = _Google();
      final older = google.begin();
      expect(await older.chooseAccount(), isNotNull);
      final newer = google.begin();
      expect(await newer.chooseAccount(), isNotNull);
      newer.keepSession();
      older.close();
      await Future<void>.delayed(Duration.zero);
      expect(google.clears, 1);
      await google.clear();
      expect(google.clears, 2);
    },
  );

  testWidgets(
    'password account requires confirmation without creating another user',
    (tester) async {
      final backend = SessionBackend(
        (_) => (
          409,
          {
            'error': {'code': 'GOOGLE_LINK_REQUIRED', 'message': 'Link'},
          },
        ),
      );
      await start(tester, backend, _Google());
      await tap(tester, 'Sign in');
      await tap(tester, 'Continue with Google');
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('test@example.com'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(backend.requests, hasLength(1));
    },
  );

  for (final agency in [true, false]) {
    testWidgets(
      'Google signup submits the ${agency ? 'agency' : 'traveler'} form without OTP',
      (tester) async {
        final role = agency ? 'agency_owner' : 'traveler';
        final registrationPath =
            '/auth/google/register/${agency ? 'agency' : 'traveler'}';
        var rejected = false;
        final backend = SessionBackend(
          (r) => switch (r.path) {
            '/auth/google' => (
              409,
              {
                'error': {
                  'code': 'GOOGLE_REGISTRATION_REQUIRED',
                  'message': 'Register',
                },
              },
            ),
            _ when r.path == registrationPath && !rejected => (
              422,
              {
                'error': {
                  'code': 'REQUEST_VALIDATION_FAILED',
                  'message': 'Raw backend message',
                  'details': [
                    {
                      'location': [
                        'body',
                        agency ? 'contact_phone_e164' : 'date_of_birth',
                      ],
                      'type': agency
                          ? 'value_error'
                          : 'traveler_registration_minimum_age',
                      'message': 'Raw validation error',
                    },
                  ],
                },
              },
            ),
            _ when r.path == registrationPath => (
              201,
              {
                'access_token': 'issued',
                'refresh_token': 'refresh',
                'account_type': role,
                'expires_in': 900,
              },
            ),
            '/auth/session' => (
              200,
              {
                'user_id': 'user',
                'account_type': role,
                'account_status': 'active',
                'google_uid': 'test-uid',
              },
            ),
            _ => (404, {}),
          },
        );
        final container = await start(tester, backend, _Google());
        await tap(tester, 'Sign in');
        await tap(tester, 'Continue with Google');
        await tap(tester, agency ? 'Travel agency' : 'Traveler');
        Future<void> submit() async {
          if (agency) {
            await tap(tester, 'Continue to owner details');
            if (find.text('Create agency account').evaluate().isEmpty) return;
            await completeTestOwnerScan(tester);
          }
          await tap(tester, agency ? 'Create agency account' : 'Create traveler account');
        }
        final selectedEmail = find.widgetWithText(
          TextField,
          'test@example.com',
        );
        expect(tester.widget<TextField>(selectedEmail).readOnly, isTrue);
        await submit();
        expect(
          backend.requests.where((r) => r.path == registrationPath),
          isEmpty,
        );
        if (agency) {
          await tester.enterText(
            find.widgetWithText(TextFormField, 'Agency name'),
            'Atlas',
          );
        }
        final phone = find.byWidgetPredicate(
          (widget) =>
              widget is TextField && widget.keyboardType == TextInputType.phone,
        );
        await tester.ensureVisible(phone);
        await tester.enterText(phone, '0555123456');
        if (!agency) {
          await tap(tester, 'Choose date');
          final picker = tester.widget<DatePickerDialog>(
            find.byType(DatePickerDialog),
          );
          expect(picker.initialDate, picker.lastDate);
          await tap(tester, 'OK');
          await tap(tester, 'Wilaya of residence');
          await tap(tester, '16 - Algiers');
        }
        await submit();
        expect(
          find.text(
            agency
                ? 'Enter a valid Algerian phone number'
                : 'You must be at least 12 years old to create an account.',
          ),
          findsOneWidget,
        );
        expect(find.text('Raw validation error'), findsNothing);
        expect(tester.widget<TextField>(phone).controller!.text, '0555123456');
        expect(
          tester.widget<TextField>(selectedEmail).controller!.text,
          'test@example.com',
        );
        expect(container.read(sessionGateProvider).state, SessionState.guest);
        rejected = true;
        if (agency) {
          await tester.ensureVisible(phone);
          await tester.enterText(phone, '00213 555 12 34 57');
        } else {
          final dateField = find.byWidgetPredicate(
            (widget) =>
                widget is InputDecorator &&
                widget.decoration.labelText == 'Date of birth',
          );
          await tester.ensureVisible(dateField);
          await tester.tap(dateField);
          await advanceAuthAnimations(tester);
          final dialog = find.byType(DatePickerDialog);
          await tester.tap(find.byTooltip('Switch to input'));
          await advanceAuthAnimations(tester);
          await tester.enterText(
            find.descendant(of: dialog, matching: find.byType(TextField)),
            '03/12/1998',
          );
          await tap(tester, 'OK');
          expect(
            find.text(
              'You must be at least 12 years old to create an account.',
            ),
            findsNothing,
          );
        }
        await submit();
        expect(
          container.read(sessionGateProvider).state,
          agency ? SessionState.agency : SessionState.traveler,
        );
        final requests = backend.requests.where(
          (r) => r.path == registrationPath,
        );
        expect(requests, hasLength(2));
        final request = requests.last;
        expect(
          request.data,
          containsPair('id_token', 'firebase-token-placeholder'),
        );
        expect(request.data, isNot(contains('password')));
        expect(request.data, isNot(contains('email')));
        if (!agency) expect(request.data['date_of_birth'], '1998-03-12');
        expect(
          backend.requests.where((r) => r.path.startsWith('/auth/register')),
          isEmpty,
        );
      },
    );

    testWidgets(
      'returning Google user opens the verified ${agency ? "agency" : "traveler"} destination',
      (tester) async {
        final role = agency ? 'agency_owner' : 'traveler';
        var expired = false;
        final backend = SessionBackend(
          (r) => switch (r.path) {
            '/auth/google' => (
              200,
              {
                'access_token': 'issued',
                'refresh_token': 'refresh',
                'account_type': role,
                'expires_in': 900,
              },
            ),
            '/auth/session' when expired => (401, {}),
            '/auth/refresh' => (401, {}),
            '/auth/session' => (
              200,
              {
                'user_id': 'user',
                'account_type': role,
                'account_status': 'active',
                'google_uid': 'test-uid',
              },
            ),
            '/agency/me' => (
              200,
              {
                'agency_id': 'id',
                'agency_name': 'Atlas',
                'contact_phone_e164': '+213555123456',
                'verification_status': 'unverified',
              },
            ),
            '/agency/trips' => (200, []),
            '/trips' => (
              200,
              {
                'items': [],
                'total': 0,
                'limit': 20,
                'offset': 0,
                'has_more': false,
              },
            ),
            _ => (404, {}),
          },
        );
        final google = _Google();
        final container = await start(tester, backend, google);
        await tap(tester, 'Sign in');
        await tap(tester, 'Continue with Google');
        expect(
          backend.requests
              .where((r) => r.path == '/auth/session')
              .single
              .headers['Authorization'],
          'Bearer issued',
        );
        expect(container.read(sessionGateProvider).googleUid, 'test-uid');
        expect(
          container
              .read(appRouterProvider)
              .routerDelegate
              .currentConfiguration
              .uri
              .path,
          agency ? '/agency' : '/traveler',
        );
        expect(find.byType(AuthMethodPage), findsNothing);
        expect(find.byType(AccountTypePage), findsNothing);
        final clearsBeforeExpiry = google.clears;
        expired = true;
        final rejected = expectLater(
          backend.client.get('/auth/session'),
          throwsA(isA<ApiException>()),
        );
        await advanceAuthAnimations(tester);
        await rejected;
        expect(container.read(sessionGateProvider).state, SessionState.guest);
        expect(google.clears, clearsBeforeExpiry + 1);
      },
    );
  }
}
