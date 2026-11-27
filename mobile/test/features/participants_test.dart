import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/companions/participants_page.dart';

void main() {
  testWidgets('participants page shows companion and supports removal', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ParticipantsPage()));

    expect(find.text('Add Companions'), findsOneWidget);
    expect(find.text('2. Yasmine Benali'), findsOneWidget);
    await tester.tap(find.text('× Remove'));
    await tester.pump();
    expect(find.text('2. Yasmine Benali'), findsNothing);
    expect(
      find.text('+ Add Another Participant (5 spots left)'),
      findsOneWidget,
    );
  });
}
