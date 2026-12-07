import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:mobile/core/widgets/offline_banner.dart';
import 'package:mobile/features/reservations/my_reservations_page.dart';
import 'package:mobile/providers/reservation_providers.dart';

import '../support/offline_test_overrides.dart';

void main() {
  testWidgets('offline and backend outage banners describe saved information', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SafraOfflineBanner(status: SafraConnection.offline),
        ),
      ),
    );
    expect(find.text("You're offline"), findsOneWidget);
    expect(find.text('Showing previously saved information.'), findsOneWidget);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SafraOfflineBanner(status: SafraConnection.backendUnavailable),
        ),
      ),
    );
    expect(find.text("Safra can't connect right now"), findsOneWidget);
  });

  testWidgets('an uncached reservation list has an offline empty state', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...offlineTestOverrides(),
          myReservationsProvider.overrideWith(
            (ref) async => throw const OfflineCacheMiss(),
          ),
        ],
        child: const MaterialApp(home: MyReservationsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("You're offline"), findsOneWidget);
    expect(
      find.textContaining("hasn't been saved on your device yet"),
      findsOneWidget,
    );
    expect(find.text('No reservations in this category yet.'), findsNothing);
  });
}
