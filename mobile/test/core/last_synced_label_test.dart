import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/widgets/last_synced_label.dart';
import 'package:mobile/providers/offline_cache_providers.dart';

void main() {
  testWidgets('last sync time is shown only while offline', (tester) async {
    const scope = CacheScopeKey('public_trip_detail', 'trip', isPublic: true);
    final connection = ConnectivityService(
      initialStatus: SafraConnection.online,
    );
    addTearDown(connection.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityServiceProvider.overrideWithValue(connection),
          lastSyncedProvider(scope)
              .overrideWith((ref) async => DateTime.now().toUtc()),
        ],
        child: const MaterialApp(
          home: Scaffold(body: LastSyncedLabel(scope: scope)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Last synchronized'), findsNothing);

    connection.reportRequestFailure();
    await tester.pumpAndSettle();
    expect(find.textContaining('Last synchronized'), findsOneWidget);

    connection.reportRequestSuccess();
    await tester.pumpAndSettle();
    expect(find.textContaining('Last synchronized'), findsNothing);
  });
}
