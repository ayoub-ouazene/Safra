import 'package:mobile/features/trip_details/location_picker.dart';
import 'package:mobile/data/repositories/geocoding_repository.dart';
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/locale_controller.dart';
import 'package:mobile/core/widgets/language_setting_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/data/repositories/trips_repository.dart';
import 'package:mobile/features/explore/explore_page.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/providers/offline_cache_providers.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../support/offline_test_overrides.dart';

void main() {
  testWidgets('guest can choose, change and clear a nearby reference', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 1500);
    addTearDown(tester.view.reset);
    final requests = <RequestOptions>[];
    final dio = Dio();
    addTearDown(dio.close);
    dio.interceptors.add(InterceptorsWrapper(onRequest: (r,h) {
      requests.add(r);
      final page = _page(0);
      if (r.path == '/trips/nearby') page['items'][0]['distance_km'] = 2.3;
      h.resolve(Response(requestOptions:r, data:page));
    }));
    await tester.pumpWidget(ProviderScope(overrides:[
      ...offlineTestOverrides(), tripsRepositoryProvider.overrideWithValue(TripsRepository(dio)),
    ], child: const MaterialApp(localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales, home: ExplorePage(guestMode:true))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soonest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nearest departure').last);
    await tester.pumpAndSettle();
    expect(find.byType(LocationPicker), findsOneWidget);
    expect(find.textContaining('point you choose'), findsOneWidget);
    Future<void> pick(double latitude) async {
      Navigator.of(tester.element(find.byType(LocationPicker))).pop(MapPlace((latitude:latitude, longitude:1.32), 'My point'));
      await tester.pumpAndSettle();
      expect(requests.last.path, '/trips/nearby');
      expect(requests.last.data['reference_latitude'],latitude);
      expect(find.text('About 2.3 km to departure'), findsOneWidget);
    }
    await pick(35);
    await tester.tap(find.text('Change reference location'));
    await tester.pumpAndSettle();
    expect(tester.widget<LocationPicker>(find.byType(LocationPicker)).point!.latitude, 35);
    await pick(36);
    await tester.tap(find.byTooltip('Clear reference location'));
    await tester.pumpAndSettle();
    expect(requests.last.path, '/trips');
    expect(find.text('About 2.3 km to departure'), findsNothing);
  });

  testWidgets('guest changes language and opens agency registration', (tester) async {
    final dio = Dio(BaseOptions(baseUrl: 'https://safra.example/api/v1'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (r, h) =>
      h.resolve(Response(requestOptions: r, statusCode: 200, data: _page(0)))));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const ExplorePage(guestMode: true)),
      GoRoute(path: '/auth-method', builder: (_, state) => Text(state.uri.query)),
    ]);
    addTearDown(router.dispose);
    addTearDown(dio.close);
    await tester.pumpWidget(ProviderScope(overrides: [
      ...offlineTestOverrides(), tripsRepositoryProvider.overrideWithValue(TripsRepository(dio)),
    ], child: Consumer(builder: (_, ref, _) => MaterialApp.router(
      routerConfig: router, locale: ref.watch(localeControllerProvider),
      supportedLocales: supportedAppLocales, localizationsDelegates: AppLocalizations.localizationsDelegates))));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(LanguageSettingTile), matching: find.byType(DropdownButton<String>)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Français').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inscrire mon agence'));
    await tester.pumpAndSettle();
    expect(find.text('mode=register&role=agency'), findsOneWidget);
  });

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
              data: _page(0),
            ),
          );
        },
      ),
    );
    await _openExplore(tester, dio);
    expect(find.text('Sahara escape'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ExplorePage)),
    );
    container.read(cacheRevisionProvider.notifier).state++;
    container.read(cacheCollectionRevisionProvider('notifications').notifier).state++;
    await tester.pump(const Duration(milliseconds: 50));
    expect(calls, 1);
    container.read(cacheCollectionRevisionProvider('public_trips').notifier).state++;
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
  testWidgets('page two retries at its original offset', (tester) async {
    final dio = Dio(BaseOptions(baseUrl: 'https://safra.example/api/v1'));
    addTearDown(dio.close);
    final offsets = <int>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      final offset = request.queryParameters['offset'] as int;
      offsets.add(offset);
      if (offsets.length == 2) {
        handler.reject(DioException(requestOptions: request));
      } else {
        handler.resolve(Response(requestOptions: request, statusCode: 200,
            data: _page(offset, hasMore: offset == 0)));
      }
    }));
    await _openExplore(tester, dio);
    await tester.drag(find.byType(ListView).first, const Offset(0, -1000));
    await tester.pumpAndSettle();
    final retry = find.widgetWithText(OutlinedButton, 'Retry');
    await Scrollable.ensureVisible(tester.element(retry), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(offsets, [0, 1, 1]);
    expect(find.text('Sahara escape'), findsOneWidget);
    expect(find.text('Coastal walk'), findsOneWidget);
  });
}

Future<void> _openExplore(WidgetTester tester, Dio dio) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...offlineTestOverrides(),
          tripsRepositoryProvider.overrideWithValue(TripsRepository(dio)),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ExplorePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
}

Map<String, dynamic> _page(int offset, {bool hasMore = false}) => {
                'items': [
                  {
                    'trip': {
                      'id': 'trip-$offset',
                      'title': offset == 0 ? 'Sahara escape' : 'Coastal walk',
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
                'total': hasMore || offset > 0 ? 2 : 1,
                'limit': 20,
                'offset': offset,
                'has_more': hasMore,
              };
