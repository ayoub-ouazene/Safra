import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/data/repositories/geocoding_repository.dart';
import 'package:mobile/features/trip_details/location_picker.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/trip_coordinates.dart';
import 'package:mobile/features/trip_details/trip_location_map.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/features/agency/agency_catalogs.dart';
import 'package:mobile/features/trip_details/wilaya_map_centers.dart';

void main() {
  test('city centering requires a matching localized wilaya seat', () {
    const algiers = AgencyCatalogOption(
      code: '16',
      label: 'Alger',
      labelAr: 'الجزائر',
    );
    for (final name in ['Alger', ' ALGIERS ', 'الجزائر']) {
      expect(matchesWilayaSeat(name, algiers), isTrue);
    }
    expect(matchesWilayaSeat('Bab Ezzouar', algiers), isFalse);
    expect(wilayaRegionalZoom('16'), lessThan(11));
    expect(wilayaRegionalZoom('11'), lessThan(wilayaRegionalZoom('16')));
  });

  testWidgets('unknown region fits Algeria without setting a pin', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ProviderScope(
          child: LocationPicker(
            title: 'Location',
            tileProvider: _MemoryTiles(),
          ),
        ),
      ),
    );
    final options = tester.widget<FlutterMap>(find.byType(FlutterMap)).options;
    expect(options.initialCenter.latitude, algeriaMapCenter.latitude);
    expect(find.byIcon(Icons.location_on), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Review location'),
          )
          .onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'saved pin wins on open and agency address falls back to the registered city',
    (tester) async {
      final dio = Dio();
      addTearDown(dio.close);
      final queries = <String>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            queries.add(request.data['query'] as String);
            final city = {
              'latitude': 35.37,
              'longitude': 1.32,
              'label': 'Tiaret',
              'city': 'Tiaret',
              'wilaya_code': '14',
              'zoom': 13,
            };
            handler.resolve(
              Response(
                requestOptions: request,
                data: queries.length == 1 ? [] : [city],
              ),
            );
          },
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            geocodingRepositoryProvider.overrideWithValue(
              GeocodingRepository(dio),
            ),
          ],
          child: _app(
            LocationPicker(
              title: 'Départ',
              point: const (latitude: 36.8, longitude: 3.1),
              hint: const LocationHint(code: '16', city: 'Alger'),
              agency: const LocationHint(
                code: '14',
                city: 'Tiaret',
                address: 'Rue inconnue',
              ),
              wilayas: const [AgencyCatalogOption(code: '14', label: 'Tiaret')],
              tileProvider: _MemoryTiles(),
            ),
            locale: const Locale('fr'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final camera = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!
          .camera;
      expect(camera.center.latitude, 36.8);
      expect(queries, isEmpty);
      await tester.tap(find.text('Utiliser l’adresse de l’agence'));
      await tester.pumpAndSettle();
      expect(queries, ['Rue inconnue, Tiaret', 'Tiaret']);
      final located = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!
          .camera;
      expect(located.center.latitude, 35.37);
      expect(located.zoom, 13);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Vérifier le lieu'),
            )
            .onPressed,
        isNull,
      );
    },
  );

  test('cached JSON keeps zero and rejects incomplete or invalid pairs', () {
    final cached = jsonDecode(
      jsonEncode({
        'departure_latitude': 0,
        'departure_longitude': 3.0536,
        'destination_latitude': 91,
        'destination_longitude': 5,
      }),
    ) as Map<String, dynamic>;
    expect(readTripCoordinates(cached, 'departure'), (
      latitude: 0.0,
      longitude: 3.0536,
    ));
    expect(readTripCoordinates(cached, 'destination'), isNull);
    expect(readTripCoordinates({}, 'departure'), isNull);
  });

  for (final lookupFails in [false, true]) {
    testWidgets('search, adjust, and review a pin (outage: $lookupFails)', (
      tester,
    ) async {
      final dio = Dio();
      addTearDown(dio.close);
      final requests = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, handler) {
            requests.add(r);
            final place = {
              'latitude': 35.371,
              'longitude': 1.321,
              'city': 'Tiaret',
              'wilaya_code': '14',
              'provider': 'geoapify',
              'label': 'Tiaret station',
              'zoom': 17,
            };
            if (lookupFails && r.path.endsWith('reverse')) {
              handler.reject(DioException(requestOptions: r));
            } else {
              handler.resolve(
                Response(
                  requestOptions: r,
                  data: r.path.endsWith('search') ? [place] : place,
                ),
              );
            }
          },
        ),
      );
      MapPlace? selected;
      final tiles = _MemoryTiles();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            geocodingRepositoryProvider.overrideWithValue(
              GeocodingRepository(dio),
            ),
          ],
          child: _app(
            Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  selected = await Navigator.push<MapPlace>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LocationPicker(
                        title: 'Departure',
                        agency: const LocationHint(code: '16'),
                        wilayas: const [
                          AgencyCatalogOption(code: '14', label: 'Tiaret'),
                        ],
                        tileProvider: tiles,
                      ),
                    ),
                  );
                },
                child: const Text('Open picker'),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          tiles.image,
          tester.element(find.text('Open picker')),
        ),
      );
      await tester.tap(find.text('Open picker'));
      await tester.pumpAndSettle();
      final map = find.byType(FlutterMap);
      expect(
        tester.widget<FlutterMap>(map).options.initialCenter.latitude,
        36.75,
      );
      final review = find.widgetWithText(FilledButton, 'Review location');
      expect(tester.widget<FilledButton>(review).onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'station');
      await tester.pump();
      expect(requests, isEmpty);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Powered by Geoapify'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      if (!tripTilesDefault) expect(find.text(tripTilesAttribution), findsOneWidget);
      await tester.tap(find.text('Tiaret station'));
      await tester.pumpAndSettle();
      await tester.drag(map, const Offset(-35, 20));
      await tester.pumpAndSettle();
      expect(requests.length, 1);
      await tester.tap(review);
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(FilledButton, 'Confirm location');
      final center = requests.last.data as Map;
      expect(center['longitude'], isNot(1.321));
      if (lookupFails) {
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tiaret').last);
        await tester.pumpAndSettle();
        for (final (label, value) in [
          ('City', 'Tiaret'),
          ('Address', 'Station entrance'),
        ]) {
          final field = find.byWidgetPredicate(
            (w) => w is TextField && w.decoration?.labelText == label,
          );
          await tester.enterText(field, value);
        }
      }
      expect(selected, isNull);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(selected!.point.longitude, center['longitude']);
      expect(selected!.wilayaCode, '14');
      expect(selected!.city, 'Tiaret');
      expect(
        selected!.label,
        lookupFails ? 'Station entrance' : 'Tiaret station',
      );
    });
  }

  testWidgets(
    'an unavailable basemap preserves saved coordinates in Arabic RTL',
    (tester) async {
      await tester.pumpWidget(
        _app(
          const TripLocationMap(
            title: 'موقع الوصول الدقيق',
            point: (latitude: 0.0, longitude: 12.25),
          ),
          locale: const Locale('ar'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 13));
      final title = find.text('موقع الوصول الدقيق');
      expect(Directionality.of(tester.element(title)), TextDirection.rtl);
      expect(find.textContaining('طبقات الخريطة غير متاحة'), findsOneWidget);
      final camera = tester.widget<FlutterMap>(find.byType(FlutterMap)).options;
      expect(camera.initialZoom, 13);
      expect(camera.initialCenter.longitude, 12.25);
      expect(camera.initialCenter.latitude, 0);
      expect(find.text('0.000000, 12.250000'), findsNothing);
      expect(find.text('تم تحديد موقع دقيق'), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    },
  );

  testWidgets(
    'directions open an external URL with full coordinate precision',
    (tester) async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => openTripLocationLink(
                  context,
                  tripDirectionsUri((latitude: 36.123456789, longitude: 0)),
                ),
                child: const Text('Itinéraire'),
              ),
            ),
          ),
          locale: const Locale('fr'),
        ),
      );
      await tester.tap(find.text('Itinéraire'));
      await tester.pumpAndSettle();
      final url = Uri.parse(calls.single.arguments['url'] as String);
      expect(url.path, '/maps/dir/');
      expect(url.queryParameters['destination'], '36.123456789,0.0');
      expect(calls.single.arguments['useWebView'], isFalse);
      expect(
        find.textContaining('Impossible d’ouvrir le lien'),
        findsOneWidget,
      );
    },
  );
}

Widget _app(Widget home, {Locale locale = const Locale('en')}) => MaterialApp(
  home: home,
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
);

class _MemoryTiles extends TileProvider {
  final image = MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
  );

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      image;
}
