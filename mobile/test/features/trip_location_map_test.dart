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
        const TripLocationMap(title: 'Location', point: null, editing: true),
      ),
    );
    final options = tester.widget<FlutterMap>(find.byType(FlutterMap)).options;
    expect(options.initialCameraFit, isA<CameraFit>());
    expect(find.byIcon(Icons.location_pin), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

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

  testWidgets('pin waits for confirmation and uses the selected wilaya', (
    tester,
  ) async {
    TripCoordinates? selected;
    final tiles = _MemoryTiles();
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await Navigator.of(context).push<TripCoordinates>(
                MaterialPageRoute(
                  builder: (_) => TripLocationMap(
                    title: 'Departure',
                    point: null,
                    wilayaCode: '16',
                    editing: true,
                    tileProvider: tiles,
                  ),
                ),
              );
            },
            child: const Text('Open picker'),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () =>
          precacheImage(tiles.image, tester.element(find.text('Open picker'))),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    final map = find.byType(FlutterMap);
    expect(
      tester.widget<FlutterMap>(map).options.initialCenter.latitude,
      36.75,
    );
    expect(tester.widget<FlutterMap>(map).options.initialZoom, 8);
    final confirm = find.widgetWithText(FilledButton, 'Confirm pin');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    expect(find.text('Tap the map to place or move the pin.'), findsOneWidget);
    await tester.tapAt(tester.getCenter(map));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.location_pin), findsOneWidget);
    expect(selected, isNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(selected!.latitude, closeTo(36.75, .01));
    expect(selected!.longitude, closeTo(3.06, .01));
  });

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
