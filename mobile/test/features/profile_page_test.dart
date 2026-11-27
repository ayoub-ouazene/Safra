import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/profile/profile_page.dart';

void main() {
  testWidgets('profile page renders English settings and selects language', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
    expect(find.text('Traveler Profile'), findsOneWidget);
    expect(find.text('Amina Benali'), findsOneWidget);
    await tester.tap(find.text('Français'));
    await tester.pump();
    expect(find.text('Language Preferences'), findsOneWidget);
  });
}
