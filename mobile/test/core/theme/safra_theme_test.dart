import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/core/widgets/safra_logo.dart';
import 'package:mobile/core/widgets/safra_page_header.dart';

void main() {
  testWidgets('renders the English Safra welcome foundation', (tester) async {
    final tokens = TokenStorage(const FlutterSecureStorage());
    final gate = SessionGate(
      tokens,
      AuthRepository(Dio(), tokens),
      checkOnStart: false,
    )..setStateForTest(SessionState.guest);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionGateProvider.overrideWithValue(gate)],
        child: const SafraApp(),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(gate.dispose);

    expect(find.text('Discover your next journey'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Create traveler account'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('stacked header keeps title centered and uses the new brand', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SafraPageHeader(title: 'Reservation Details', showBack: true),
        ),
      ),
    );
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Reservation Details'), findsOneWidget);
    final logo = tester.widget<SafraLogo>(find.byType(SafraLogo));
    expect(logo.size, greaterThan(34));
    final image = tester.widget<Image>(find.byType(Image).first);
    expect((image.image as AssetImage).assetName, 'assets/branding/brand.png');
  });
}
