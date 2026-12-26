import '../support/auth_animation.dart';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/auth/google_auth_button.dart';
import 'package:mobile/features/auth/registration_id_scan_panel.dart';

void main() {
  late SessionGate gate;
  setUp(() {
    final tokens = TokenStorage(const FlutterSecureStorage());
    gate = SessionGate(
      tokens,
      AuthRepository(Dio(), tokens),
      checkOnStart: false,
    )..setStateForTest(SessionState.guest);
  });
  tearDown(() => gate.dispose());

  testWidgets('Android method page offers branded Google and email choices', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionGateProvider.overrideWithValue(gate)],
        child: const SafraApp(),
      ),
    );
    await advanceAuthAnimations(tester);
    await tester.ensureVisible(find.text('Create an account'));
    await tester.tap(find.text('Create an account'));
    await advanceAuthAnimations(tester);
    expect(find.text('Choose an account type'), findsOneWidget);
    await tester.tap(find.text('Traveler'));
    await advanceAuthAnimations(tester);
    expect(find.byType(GoogleAuthButton), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Create an account with email'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/branding/google_g.png')),
      findsOneWidget,
    );
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('guest reaches sign-in and sees inline validation', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionGateProvider.overrideWithValue(gate)],
        child: const SafraApp(),
      ),
    );
    await advanceAuthAnimations(tester);
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await advanceAuthAnimations(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in with email'), findsOneWidget);
    await tester.tap(find.text('Sign in with email'));
    await advanceAuthAnimations(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('switching account mode changes the email action', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionGateProvider.overrideWithValue(gate)],
        child: const SafraApp(),
      ),
    );
    await advanceAuthAnimations(tester);
    await tester.ensureVisible(find.text('Create an account'));
    await tester.tap(find.text('Create an account'));
    await advanceAuthAnimations(tester);
    expect(find.text('Choose an account type'), findsOneWidget);
    await tester.tap(find.text('Traveler'));
    await advanceAuthAnimations(tester);
    expect(find.text('Create an account with email'), findsOneWidget);
    expect(find.text('Sign in with email'), findsNothing);

    final switchToSignIn = find.text('Already have an account? Sign in');
    await tester.ensureVisible(switchToSignIn);
    await tester.tap(switchToSignIn);
    await advanceAuthAnimations(tester);
    expect(find.text('Sign in with email'), findsOneWidget);
    expect(find.text('Create an account with email'), findsNothing);
  });

  testWidgets('signup checks password length before contacting API', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionGateProvider.overrideWithValue(gate)],
        child: const SafraApp(),
      ),
    );
    await advanceAuthAnimations(tester);
    await tester.ensureVisible(find.text('Create an account'));
    await tester.tap(find.text('Create an account'));
    await advanceAuthAnimations(tester);
    expect(find.text('Choose an account type'), findsOneWidget);
    await tester.tap(find.text('Traveler'));
    await advanceAuthAnimations(tester);
    expect(find.text('Create your Safra account'), findsOneWidget);
    await tester.tap(find.text('Create an account with email'));
    await advanceAuthAnimations(tester);
    expect(find.text('Traveler details'), findsOneWidget);
    expect(find.byType(RegistrationIdScanPanel), findsNothing);
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byType(TextFormField).first,
              matching: find.byType(TextField),
            ),
          )
          .readOnly,
      isFalse,
    );
    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Create traveler account'),
    );
    await tester.tap(
      find.widgetWithText(ElevatedButton, 'Create traveler account'),
    );
    await tester.pump();
    expect(find.text('Use at least 6 characters'), findsOneWidget);
  });
}
