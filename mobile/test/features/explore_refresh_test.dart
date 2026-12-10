import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/data/repositories/trips_repository.dart';
import 'package:mobile/features/explore/explore_page.dart';
import 'package:mobile/features/agency/agency_catalog_cubit.dart';
import 'package:mobile/providers/offline_cache_providers.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../support/offline_test_overrides.dart';

void main() {
  testWidgets('a failed background refresh keeps already displayed trips', (
    tester,
  ) async {
    final dio = Dio(BaseOptions(baseUrl: 'https://safra.example/api/v1'));
    addTearDown(dio.close);
    final finishRefresh = Completer<void>();
    var calls = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          if (++calls > 1) {
            await finishRefresh.future;
            handler.reject(
              DioException(
                requestOptions: request,
                error: const ApiException('Unavailable', 503),
              ),
            );
            return;
          }
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'items': [
                  {
                    'trip': {
                      'id': 'trip',
                      'title': 'Sahara escape',
                      'description': 'A short trip',
                      'category_code': 'sahara',
                      'departure_wilaya_code': '16',
                      'departure_city': 'Algiers',
                      'departure_location': 'Station',
                      'destination_wilaya_code': '01',
                      'destination_city': 'Adrar',
                      'destination_location': 'Centre',
                      'starts_at': '2030-01-01T08:00:00Z',
                      'ends_at': '2030-01-02T08:00:00Z',
                      'duration_days': 2,
                      'price_per_person_dzd': '12000',
                      'capacity': 10,
                      'allow_companions': false,
                      'max_participants_per_reservation': 1,
                      'status': 'published',
                    },
                    'confirmed_seats': 3,
                    'available_seats': 7,
                    'agency_name': 'Atlas Travel',
                    'agency_verification_status': 'unverified',
                  },
                ],
                'total': 1,
                'limit': 20,
                'offset': 0,
                'has_more': false,
              },
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [...offlineTestOverrides()],
        child: BlocProvider(
          create: (_) => AgencyCatalogCubit()..load(),
          child: RepositoryProvider<TripsRepository>.value(
            value: TripsRepository(dio),
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: ExplorePage()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sahara escape'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ExplorePage)),
    );
    container.read(cacheRevisionProvider.notifier).state++;
    container
        .read(cacheCollectionRevisionProvider('notifications').notifier)
        .state++;
    await tester.pump(const Duration(milliseconds: 50));
    expect(calls, 1);
    container
        .read(cacheCollectionRevisionProvider('public_trips').notifier)
        .state++;
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(calls, 2);
    expect(find.text('Sahara escape'), findsOneWidget);
    finishRefresh.complete();
    await tester.pumpAndSettle();
    expect(find.text('Sahara escape'), findsOneWidget);
    expect(
      find.text('Could not load trips. Check your connection and retry.'),
      findsNothing,
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(calls, 3);
    expect(find.text('Sahara escape'), findsOneWidget);
  });
}
