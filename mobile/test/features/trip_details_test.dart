import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';

void main() {
  testWidgets('explore trip card opens trip details', (tester) async {
    await tester.pumpWidget(const SafraApp());
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Timimoun Red Oasis & Desert Dunes Trek'));
    await tester.pumpAndSettle();

    expect(find.text('Trip Details'), findsOneWidget);
    expect(find.text('Included Services'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Request Place'), 300);
    expect(find.text('Request Place'), findsOneWidget);
  });
}
