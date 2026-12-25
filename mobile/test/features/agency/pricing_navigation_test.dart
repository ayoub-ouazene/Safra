import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/agency/pricing/pricing_workbench.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../../support/offline_test_overrides.dart';
import '../../support/session_backend.dart';

void main() {
  testWidgets('pricing Back keeps the caller and Draft returns to the budget', (
    tester,
  ) async {
    const access = {'server_now': '2026-12-26T12:00:00Z'};
    var denied = false;
    Completer<TestReply>? pendingAccess;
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
        '/agency/pricing/access' when denied => (403, null),
        '/agency/pricing/access' when pendingAccess != null =>
          pendingAccess!.future,
        '/agency/pricing/access' => (200, access),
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
    final router = buildAppRouter(
      container.read(sessionGateProvider),
      initialLocation: '/agency/pricing',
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
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PricingWorkbench), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/agency');

    router.go('/agency/trips');
    await tester.pumpAndSettle();
    router.push('/agency/pricing');
    await tester.pumpAndSettle();
    final budget = find.byType(PricingWorkbench);
    final workbench = tester.state<PricingWorkbenchState>(budget);
    final capacity = find.byKey(const Key('pricing-capacity'));
    await tester.scrollUntilVisible(
      capacity,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(capacity, '35');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(AlertDialog)))!;
    await tester.tap(find.text(l10n.pricingStay));
    await tester.pumpAndSettle();
    expect(tester.state<PricingWorkbenchState>(budget), same(workbench));

    final create = tester.widget<PricingWorkbench>(budget).onCreate;
    final newDraft = create('4150.25', 35);
    await tester.pumpAndSettle();
    expect(find.byType(AgencyTripEditorPage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('4150.25'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('4150.25'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await newDraft;
    expect(tester.state<PricingWorkbenchState>(budget), same(workbench));

    pendingAccess = Completer<TestReply>();
    final lateDraft = create('4150.25', 35);
    await tester.pump();
    router.push('/agency/trips');
    await tester.pumpAndSettle();
    pendingAccess!.complete((200, access));
    await tester.pumpAndSettle();
    await lateDraft;
    expect(router.state.uri.path, '/agency/trips');
    expect(find.byType(AgencyTripEditorPage), findsNothing);

    denied = true;
    router.go('/agency/trips');
    await tester.pumpAndSettle();
    router.push('/agency/pricing');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, l10n.pricingBack));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/agency/trips');
  });
}
