import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/app.dart';

void main() {
  testWidgets('renders the English Safra welcome foundation', (tester) async {
    await tester.pumpWidget(const SafraApp());

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Safra · سفرة'), findsOneWidget);
    expect(find.text('Get Started as Traveler'), findsOneWidget);
    expect(find.text('Register as Travel Agency'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('welcome traveler action opens traveler sign-in', (tester) async {
    await tester.pumpWidget(const SafraApp());

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.text('Get Started as Traveler'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ElevatedButton, 'Sign In'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email or Phone Number'), findsOneWidget);
  });

  testWidgets('traveler sign-in create-account link opens registration', (
    tester,
  ) async {
    await tester.pumpWidget(const SafraApp());

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.text('Get Started as Traveler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
  });

  testWidgets('agency role continues to agency sign-in and registration', (
    tester,
  ) async {
    await tester.pumpWidget(const SafraApp());

    final routerContext = tester.element(find.byType(Scaffold));
    GoRouter.of(routerContext).go('/auth/role');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Travel Agency / Organizer'));
    await tester.pump();
    await tester.tap(find.text('Continue as Agency'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ElevatedButton, 'Sign In'), findsOneWidget);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Register Agency'), findsOneWidget);
    expect(find.text('Agency / Operator Name'), findsOneWidget);
  });

  testWidgets('renders sign-in form and validates required fields', (
    tester,
  ) async {
    await tester.pumpWidget(const SafraApp());

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 900));

    final routerContext = tester.element(find.byType(Scaffold));
    // Navigate through the app's public route for the auth form.
    GoRouter.of(routerContext).push('/auth/login');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign In'));
    await tester.pump();

    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
  });
}
