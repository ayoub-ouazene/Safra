import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/agency/presentation/agency_forms.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';

void main() {
  testWidgets('renders an empty Agency trips state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: const [],
        child: const MaterialApp(home: AgencyTripsPage()),
      ),
    );

    await tester.pump();
    expect(find.text('My Expeditions'), findsOneWidget);
  });

  testWidgets('shows the trip editor form', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AgencyTripEditorForm(onSubmit: (_) async {})),
      ),
    );

    expect(find.text('Trip title'), findsOneWidget);
  });
}
