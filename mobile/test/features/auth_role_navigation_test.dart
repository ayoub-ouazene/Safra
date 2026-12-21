import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/features/auth/account_type_page.dart';
import 'package:mobile/features/auth/auth_method_page.dart';
import 'package:mobile/features/auth/register_agency_page.dart';
import 'package:mobile/data/repositories/auth_repository.dart';

import '../support/session_backend.dart';

void main() {
  testWidgets('public account creation exposes traveler and agency paths', (
    tester,
  ) async {
    final backend = SessionBackend((_) => (401, null));
    final gate = SessionGate(
      backend.client,
      AuthRepository(backend.client),
      checkOnStart: false,
    )..setStateForTest(SessionState.guest);
    addTearDown(() {
      gate.dispose();
      backend.client.close();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionGateProvider.overrideWithValue(gate)],
        child: const SafraApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create an account'));
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthMethodPage), findsOneWidget);
    await tester.tap(find.text('Create an account with email'));
    await tester.pumpAndSettle();

    expect(find.byType(AccountTypePage), findsOneWidget);
    expect(find.text('Traveler'), findsOneWidget);
    expect(find.text('Travel agency'), findsOneWidget);

    await tester.tap(find.text('Travel agency'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterAgencyPage), findsOneWidget);
    expect(find.text('Create an agency account'), findsOneWidget);
  });
}
