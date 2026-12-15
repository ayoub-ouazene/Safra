import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/cache_changes.dart';
import 'package:mobile/core/widgets/last_synced_label.dart';

import '../support/test_services.dart';

void main() {
  testWidgets('last sync time is shown only while offline', (tester) async {
    const scope = CacheScopeKey('public_trip_detail', 'trip', isPublic: true);
    final connection = ConnectivityService(
      initialStatus: SafraConnection.online,
    );
    addTearDown(connection.dispose);
    await tester.pumpWidget(
      testTree(
        services: TestServices(
          connectivityService: connection,
          loadLastSynced: (id) async {
            expect(id, scope);
            return DateTime.now().toUtc();
          },
        ),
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
