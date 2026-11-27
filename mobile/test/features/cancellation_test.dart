import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/reservations/reservation_details_page.dart';
import 'package:mobile/features/reservations/waiting_list_page.dart';

void main() {
  testWidgets('confirmed reservation shows cancellation confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ReservationDetailsPage()));
    await tester.tap(find.text('Request Cancellation'));
    await tester.pumpAndSettle();
    expect(find.text('Request Cancellation?'), findsOneWidget);
    expect(find.text('Keep Reservation'), findsOneWidget);
  });

  testWidgets('waiting list supports leaving the list', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WaitingListPage()));
    await tester.tap(find.text('Leave Waiting List'));
    await tester.pumpAndSettle();
    expect(find.text('Withdraw Reservation?'), findsOneWidget);
  });
}
