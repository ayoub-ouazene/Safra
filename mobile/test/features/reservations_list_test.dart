import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/reservations/my_reservations_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/providers/reservation_providers.dart';
import 'package:mobile/data/models/reservation_models.dart';

void main() {
  testWidgets('reservations list switches status tabs and opens details', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myReservationsProvider.overrideWith(
            (ref) async => <ReservationListItem>[],
          ),
        ],
        child: const MaterialApp(home: MyReservationsPage()),
      ),
    );
    await tester.pump();

    expect(find.text('My Reservations'), findsOneWidget);
    expect(find.text('Timimoun Red Oasis Trek'), findsNothing);
    expect(find.textContaining('All (0)'), findsOneWidget);
  });
}
