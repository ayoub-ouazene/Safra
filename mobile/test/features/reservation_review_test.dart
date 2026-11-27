import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/reservations/review_reservation_page.dart';

void main() {
  testWidgets('review page submits to request sent state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReviewReservationPage()));

    expect(find.text('Review Reservation'), findsOneWidget);
    expect(find.textContaining('Yasmine Benali'), findsOneWidget);
    await tester.tap(find.text('Submit Reservation Request'));
    await tester.pumpAndSettle();

    expect(find.text('Reservation Request Sent'), findsOneWidget);
    expect(find.text('Pending Review'), findsOneWidget);
  });
}
