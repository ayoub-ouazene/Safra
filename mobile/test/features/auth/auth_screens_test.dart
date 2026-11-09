import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/features/auth/presentation/auth_screens.dart';

void main() {
  testWidgets('login validates required fields', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: const AuthPage(mode: AuthPageMode.login)),
      ),
    );

    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('This field is required'), findsOneWidget);
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);
  });

  testWidgets('signup requires consent before submission', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: const AuthPage(mode: AuthPageMode.register)),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Amina Benali',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email or phone'),
      'amina@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(
      find.text('Please accept the Safra terms to continue.'),
      findsOneWidget,
    );
  });

  testWidgets('password visibility toggle reveals password', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(home: const AuthPage(mode: AuthPageMode.login)),
      ),
    );

    final password = find.widgetWithText(TextFormField, 'Password');
    await tester.enterText(password, 'password123');
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isFalse,
    );
  });

  testWidgets('fake login navigates to traveler explore', (tester) async {
    await tester.pumpWidget(
      ProviderScope(child: SafraApp(config: AppConfig.development)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email or phone'),
      'amina@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Explore'), findsWidgets);
  });
}
