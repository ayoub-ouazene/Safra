import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/app.dart';

void main() {
  testWidgets('renders the English Safra welcome foundation', (tester) async {
    await tester.pumpWidget(const SafraApp());

    expect(find.text('Discover your next journey'), findsOneWidget);
    expect(find.text('Explore trips'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });
}
