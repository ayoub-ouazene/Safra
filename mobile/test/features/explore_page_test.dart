import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/shell/traveler_shell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/data/repositories/trips_repository.dart';
import 'package:mobile/data/repositories/reservations_repository.dart';
import 'package:mobile/features/agency/agency_catalog_cubit.dart';
import 'package:mobile/features/reservations/reservations_cubit.dart';

import '../support/offline_test_overrides.dart';

void main() {
  testWidgets('traveler shell renders Explore and switches destinations', (
    tester,
  ) async {
    final requests = <Uri>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options.uri);
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: options.path == '/me/reservations'
                  ? <dynamic>[]
                  : {
                      'items': <dynamic>[],
                      'total': 0,
                      'limit': 20,
                      'offset': 0,
                      'min_price_dzd': null,
                      'max_price_dzd': null,
                      'has_more': false,
                    },
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          ...offlineTestOverrides(),
        ],
        child: RepositoryProvider<TripsRepository>(
          create: (_) => TripsRepository(dio),
          child: RepositoryProvider<ReservationsRepository>(
            create: (_) => ReservationsRepository(dio),
            child: MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => AgencyCatalogCubit()..load()),
                BlocProvider(
                  create: (_) => ReservationsCubit(ReservationsRepository(dio)),
                ),
              ],
              child: const TestApp(),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Departure Wilaya'), findsOneWidget);
    expect(find.text('Explore Algeria'), findsOneWidget);
    expect(find.text('Explore'), findsWidgets);
    expect(requests.where((uri) => uri.path.endsWith('/trips')), isNotEmpty);
    expect(
      requests
          .firstWhere((uri) => uri.path.endsWith('/trips'))
          .queryParameters['available_only'],
      'false',
    );

    await tester.tap(find.text('Soonest').last);
    await tester.pump();
    await tester.tap(find.text('Price ↓').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      requests.where(
        (uri) => uri.queryParameters['sort_by'] == 'price_high_to_low',
      ),
      isNotEmpty,
    );

    await tester.tap(find.text('Bookings').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Bookings'), findsWidgets);
  });
}

class TestApp extends StatelessWidget {
  const TestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: TravelerShell());
  }
}
