import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/features/auth/google_auth_service.dart';
import 'package:mobile/features/auth/account_type_page.dart';
import 'package:mobile/features/auth/auth_method_page.dart';
import 'package:mobile/features/auth/login_page.dart';

import '../support/offline_test_overrides.dart';
import '../support/session_backend.dart';

class _Google extends GoogleAuthService {
  bool cancel = false;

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
    await tester.pumpAndSettle();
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
    await tester.pumpAndSettle();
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
      await tap(tester, 'Create an account');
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
      await tap(tester, 'Choose a different account type');
      await tap(tester, 'Travel agency');
      expect(find.text('test@example.com'), findsOneWidget);
      expect(find.text('Password'), findsNothing);
      expect(backend.requests, hasLength(1));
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
      'returning Google user opens the verified ${agency ? "agency" : "traveler"} destination',
      (tester) async {
        final role = agency ? 'agency_owner' : 'traveler';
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
        final container = await start(tester, backend, _Google());
        await tap(tester, agency ? 'Create an account' : 'Sign in');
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
      },
    );
  }
}
