import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/shell/traveler_shell.dart';

void main() {
  testWidgets('traveler shell renders Explore and switches destinations', (
    tester,
  ) async {
    await tester.pumpWidget(const TestApp());

    expect(find.text('Departure Wilaya'), findsOneWidget);
    expect(find.text('Timimoun Red Oasis & Desert Dunes Trek'), findsOneWidget);
    expect(find.text('Explore'), findsWidgets);

    await tester.tap(find.text('Bookings').last);
    await tester.pumpAndSettle();
    expect(find.text('My Reservations'), findsWidgets);
  });
}

class TestApp extends StatelessWidget {
  const TestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: TravelerShell());
  }
}
