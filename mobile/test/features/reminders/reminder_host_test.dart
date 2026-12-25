import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/features/reminders/reminder_host.dart';
import 'package:mobile/features/reminders/reminder_service.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../../support/offline_test_overrides.dart';
import '../../support/session_backend.dart';

void main() {
  testWidgets('Pro renewal waits for the visible profile and returns to it', (
    tester,
  ) async {
    const action = 'Renew Pro';
    const claimPath = '/me/reminders/claim';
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
        claimPath => (
          200,
          {
            'message': {
              'id': 'renewal',
              'campaign_id': 'agency_pro_expiry',
              'title': 'Your Safra Pro plan ends soon',
              'body': 'Review your plan in Billing.',
              'action_label': action,
              'action_path': '/agency/billing',
            },
          },
        ),
        '/me/reminders/renewal/events' => (204, null),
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
    final router = GoRouter(
      initialLocation: '/agency/profile',
      navigatorKey: container.read(reminderNavigatorKeyProvider),
      observers: [container.read(reminderNavigationObserverProvider)],
      routes: [
        for (final (path, title) in [
          ('/agency/profile', 'Profile'),
          ('/agency/profile/edit', 'Editor'),
          ('/agency/billing', 'Billing'),
        ])
          GoRoute(
            path: path,
            builder: (_, _) => Scaffold(body: Text(title)),
          ),
      ],
    );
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
          builder: (_, child) =>
              ReminderHost(router: router, ready: true, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(sessionGateProvider).state, SessionState.agency);
    router.push('/agency/profile/edit');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Editor'), findsOneWidget);
    expect(
      backend.requests.where((request) => request.path == claimPath),
      isEmpty,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text(action), findsOneWidget);
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
    expect(find.text('Billing'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(
      backend.requests.where((request) => request.path == claimPath),
      hasLength(1),
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Billing'), findsNothing);
  });
}
