import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';

void main() {
  testWidgets('Request Place opens trip registration form', (tester) async {
    await tester.pumpWidget(const SafraApp());
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Timimoun Red Oasis & Desert Dunes Trek'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Request Place'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Request Place'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Request Place'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Trip Registration'), findsOneWidget);
    expect(find.text('Agency Instructions'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('National ID Document Copy *'), findsOneWidget);
  });
}
