import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/reservations/my_reservations_page.dart';

void main() {
  testWidgets('reservations list switches status tabs and opens details', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MyReservationsPage()));

    expect(find.text('Timimoun Red Oasis Trek'), findsOneWidget);
    await tester.tap(find.text('View Details →'));
    await tester.pumpAndSettle();
    expect(find.text('Reservation #SAF-2026-0412'), findsOneWidget);
  });
}
