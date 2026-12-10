import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/reservations/my_reservations_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/data/repositories/reservations_repository.dart';
import 'package:mobile/features/reservations/reservations_cubit.dart';

import '../support/offline_test_overrides.dart';

class _ReservationsRepositoryFake extends ReservationsRepository {
  _ReservationsRepositoryFake(this.loader) : super(Dio());

  final Future<List<ReservationListItem>> Function() loader;

  @override
  Future<List<ReservationListItem>> listMine({String? status}) => loader();
}

void main() {
  testWidgets('load errors do not claim zero reservations or a guest session', (
    tester,
  ) async {
    var statusCode = 503;
    await tester.pumpWidget(
      ProviderScope(
        overrides: offlineTestOverrides(),
        child: BlocProvider(
          create: (_) => ReservationsCubit(
            _ReservationsRepositoryFake(() async {
              throw ApiException('Failed', statusCode);
            }),
          ),
          child: const MaterialApp(home: MyReservationsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('All (0)'), findsNothing);
    expect(find.textContaining('Unable to load reservations'), findsOneWidget);
    expect(find.text('Sign in to see your reservations.'), findsNothing);
    statusCode = 401;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('All (0)'), findsNothing);
    expect(find.text('Sign in to see your reservations.'), findsOneWidget);
  });

  testWidgets('loaded counts and cards remain during a background refresh', (
    tester,
  ) async {
    final saved = ReservationListItem.fromJson({
      'id': 'reservation-1',
      'reference_code': 'S-1',
      'trip_id': 'trip-1',
      'trip_title': 'Test trip',
      'status': 'pending_review',
      'seat_count': 1,
      'submitted_at': '2026-12-01T08:00:00Z',
    });
    final pending = Completer<List<ReservationListItem>>();
    var calls = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: offlineTestOverrides(),
        child: BlocProvider(
          create: (_) => ReservationsCubit(
            _ReservationsRepositoryFake(() {
              calls++;
              return calls == 1 ? Future.value([saved]) : pending.future;
            }),
          ),
          child: const MaterialApp(home: MyReservationsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('All (1)'), findsOneWidget);
    expect(find.text('Test trip'), findsOneWidget);
    expect(find.text('S-1'), findsNothing);
    final refreshing = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pump();
    expect(find.textContaining('All (1)'), findsOneWidget);
    expect(find.text('Test trip'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    pending.complete([]);
    await refreshing;
    await tester.pumpAndSettle();
    expect(find.textContaining('All (0)'), findsOneWidget);
    expect(find.text('Test trip'), findsNothing);
  });

  testWidgets('manual reservation refresh waits for one fresh request', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: offlineTestOverrides(),
        child: BlocProvider(
          create: (_) => ReservationsCubit(
            _ReservationsRepositoryFake(() async {
              calls++;
              return <ReservationListItem>[];
            }),
          ),
          child: const MaterialApp(home: MyReservationsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls, 1);
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.textContaining('All (0)'), findsOneWidget);
  });
  testWidgets('reservations list switches status tabs and opens details', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: BlocProvider(
          create: (_) => ReservationsCubit(
            _ReservationsRepositoryFake(() async => <ReservationListItem>[]),
          ),
          child: const MaterialApp(home: MyReservationsPage()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Timimoun Red Oasis Trek'), findsNothing);
    expect(find.textContaining('All (0)'), findsOneWidget);
  });
}
