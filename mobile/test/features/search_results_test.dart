import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';

void main() {
  testWidgets('Explore search opens search results', (tester) async {
    await tester.pumpWidget(const SafraApp());
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    expect(find.text('Search Results'), findsOneWidget);
    expect(find.text('24 trips found'), findsOneWidget);
    expect(find.text('Timimoun Red Oasis Trek'), findsOneWidget);
  });
}
