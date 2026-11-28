import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/reservations/withdraw_reservation_dialog.dart';

void main() {
  testWidgets('pending reservation withdrawal requires confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showWithdrawReservationDialog(context, confirmed: false),
              child: const Text('Cancel request'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Cancel request'));
    await tester.pumpAndSettle();
    expect(find.text('Withdraw Reservation?'), findsOneWidget);
  });
}
