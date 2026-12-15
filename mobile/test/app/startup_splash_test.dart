import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_cubit.dart';
import 'package:mobile/app/startup_splash.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/trip_details/trip_details_page.dart';

import '../support/test_services.dart';

void main() {
  testWidgets('assembled mark remains until the destination is ready', (
    tester,
  ) async {
    var completed = false;

    Widget screen(bool ready) => MaterialApp(
      home: Scaffold(
        body: Stack(
          children: [
            const Center(child: Text('First screen')),
            StartupSplash(ready: ready, onComplete: () => completed = true),
          ],
        ),
      ),
    );

    await tester.pumpWidget(screen(false));
    expect(find.byType(StartupSplash), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    expect(completed, isFalse);
    await tester.tap(find.byType(StartupSplash));
    await tester.pump();
    expect(find.byType(StartupSplash), findsOneWidget);

    await tester.pumpWidget(screen(true));
    await tester.pumpWidget(screen(false));
    await tester.pump(const Duration(milliseconds: 1100));
    expect(completed, isFalse);

    await tester.pumpWidget(screen(true));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 400));
    expect(completed, isTrue);
  });

  testWidgets('a cold trip link waits for its first result', (tester) async {
    final client = ApiClient();
    final gate = SessionCubit(
      client,
      AuthRepository(client),
      checkOnStart: false,
    )..setStateForTest(SessionState.traveler, 'traveler');
    final router = GoRouter(
      initialLocation: '/traveler/trip-details',
      routes: [
        GoRoute(
          path: '/traveler/trip-details',
          builder: (_, _) => const TripDetailsPage(tripId: 'trip-id'),
        ),
      ],
    );
    final trip = Completer<Trip?>();
    addTearDown(() {
      router.dispose();
      gate.close();
      client.close();
    });

    await tester.pumpWidget(
      testTree(
        services: TestServices(
          sessionGate: gate,
          appRouter: router,
          loadTripDetails: (id) {
            expect(id, 'trip-id');
            return trip.future;
          },
          loadReservations: () async => [],
        ),
        child: const SafraApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(StartupSplash), findsOneWidget);

    trip.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(StartupSplash), findsNothing);
    expect(find.text('Trip not found'), findsOneWidget);
  });
}
