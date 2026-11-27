import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';

void main() {
  testWidgets('search filter action opens the filter page', (tester) async {
    await tester.pumpWidget(const SafraApp());
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter trips'));
    await tester.pumpAndSettle();

    expect(find.text('Filter Trips'), findsOneWidget);
    expect(find.text('Departure Wilaya'), findsOneWidget);
    expect(find.text('Sort Trips'), findsOneWidget);
    expect(find.text('Recommended by Safra'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Reset All Filters'), 300);
    await tester.scrollUntilVisible(
      find.text('Apply Filters (24 Trips)'),
      -300,
    );
    await tester.tap(find.text('Apply Filters (24 Trips)'));
    await tester.pumpAndSettle();
    expect(find.text('Search Results'), findsOneWidget);
  });
}
