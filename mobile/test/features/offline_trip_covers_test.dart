import 'dart:io';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:mobile/core/storage/trip_cover_cache.dart';
import 'package:mobile/core/storage/trip_cover_store_io.dart';
import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/core/widgets/offline_banner.dart';
import 'package:mobile/core/widgets/public_trip_cover.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/features/explore/explore_page.dart';
import 'package:mobile/features/explore/remote_trip_card.dart';
import 'package:mobile/features/reservations/reservation_details_page.dart';
import 'package:mobile/features/trip_details/shared_trip_page.dart';
import 'package:mobile/features/trip_details/trip_details_page.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/providers/offline_cache_providers.dart';
import 'package:mobile/providers/reservation_detail_providers.dart';
import 'package:mobile/providers/reservation_providers.dart';
import 'package:mobile/providers/trip_providers.dart';

import '../support/trip_cover_fixtures.dart';

const _captureDirectory = String.fromEnvironment('SAFRA67_CAPTURE_DIR');
const _tripId = 'fcf2b4de-4675-4dea-aaf8-506029c8bd13';

Map<String, dynamic> tripJson({
  String id = _tripId,
  String title = 'Djanet and the Tassili',
}) => {
  'id': id,
  'title': title,
  'description': 'A guided expedition from Algiers to the Tassili.',
  'category_code': 'sahara',
  'departure_wilaya_code': '16',
  'departure_city': 'Algiers',
  'departure_location': 'Station',
  'destination_wilaya_code': '56',
  'destination_city': 'Djanet',
  'destination_location': 'Camp',
  'starts_at': DateTime.now()
      .toUtc()
      .add(const Duration(days: 60))
      .toIso8601String(),
  'ends_at': DateTime.now()
      .toUtc()
      .add(const Duration(days: 62))
      .toIso8601String(),
  'duration_days': 3,
  'price_per_person_dzd': '12000.00',
  'capacity': 8,
  'allow_companions': true,
  'max_participants_per_reservation': 3,
  'status': 'published',
};

Map<String, dynamic> tripPage(String? cover) => {
  'items': [
    {
      'trip': tripJson(),
      'cover_image_url': cover,
      'confirmed_seats': 2,
      'available_seats': 6,
      'agency_name': 'Tassili Horizons',
      'agency_verification_status': 'verified',
    },
  ],
  'total': 1,
  'offset': 0,
  'limit': 20,
  'has_more': false,
};

Finder get _paintedCover => find.descendant(
  of: find.byType(PublicTripCover),
  matching: find.byWidgetPredicate(
    (widget) => widget is RawImage && widget.image != null,
  ),
);

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 120; i++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 12)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(finder, findsWidgets);
}

void main() {
  late Directory root;
  setUp(
    () async => root = await Directory.systemTemp.createTemp('safra67-widget-'),
  );
  tearDown(() async => root.delete(recursive: true));

  testWidgets(
    'Explore and search restore the same cover after restart and account change',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 1010);
      addTearDown(tester.view.reset);
      final bytes = await tester.runAsync(
        () => File('assets/images/trips/trip1.jpg').readAsBytes(),
      );
      final url = coverUri('djanet').toString();
      final imageAdapter = CoverAdapter(
        (_) => coverResponse(bytes!, mime: 'image/jpeg'),
      );
      final online = _Session(root, imageAdapter, url: url);
      await online.mount(
        tester,
        const ExplorePage(guestMode: true),
        capture: _captureDirectory.isNotEmpty,
      );
      await _until(tester, _paintedCover);
      expect(online.paths, ['/trips']);
      expect(imageAdapter.requests, hasLength(1));
      expect(find.byTooltip('Share trip'), findsOneWidget);
      await _capture(tester, online.boundary, 'explore-online');
      await online.mount(
        tester,
        const ExplorePage(guestMode: true, initialFilters: {'query': 'Djanet'}),
      );
      await _until(tester, _paintedCover);
      expect(online.paths, ['/trips', '/trips']);
      expect(imageAdapter.requests, hasLength(1));
      await tester.runAsync(
        () => online.container.read(offlineCacheProvider).clearAccount('first'),
      );
      await online.close(tester);

      final offline = _Session(
        root,
        imageAdapter,
        url: url,
        connected: false,
        account: 'second',
      );
      await offline.mount(
        tester,
        const ExplorePage(guestMode: true),
        capture: _captureDirectory.isNotEmpty,
      );
      await _until(tester, _paintedCover);
      expect(find.text("You're offline"), findsOneWidget);
      expect(find.text('Djanet and the Tassili'), findsOneWidget);
      expect(find.byIcon(Icons.landscape_outlined), findsNothing);
      await _capture(tester, offline.boundary, 'explore-offline-restart');
      await offline.mount(
        tester,
        const ExplorePage(guestMode: true, initialFilters: {'query': 'Djanet'}),
      );
      await _until(tester, _paintedCover);
      expect(offline.paths, isEmpty);
      expect(imageAdapter.requests, hasLength(1));
      await offline.close(tester);
    },
  );

  testWidgets(
    'failed covers fall back and an offline miss refreshes after reconnect',
    (tester) async {
      final url = coverUri('temporarily-missing').toString();
      var available = false;
      final imageAdapter = CoverAdapter(
        (_) => available
            ? coverResponse(coverPng(39, 110, 80))
            : ResponseBody.fromString('unavailable', 503),
      );
      final session = _Session(root, imageAdapter, url: url);
      await session.mount(tester, const ExplorePage());
      await _until(tester, find.byIcon(Icons.landscape_outlined));
      await _until(tester, find.byType(RemoteTripCard));
      for (var i = 0; i < 120 && imageAdapter.requests.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(imageAdapter.requests, hasLength(1));
      expect(find.text('Djanet and the Tassili'), findsOneWidget);
      expect(_paintedCover, findsNothing);
      session.connected = false;
      await session.connection.check();
      await tester.pump();
      expect(find.byIcon(Icons.landscape_outlined), findsOneWidget);
      expect(imageAdapter.requests, hasLength(1));

      available = true;
      session.connected = true;
      await session.connection.check();
      await _until(tester, _paintedCover);
      expect(imageAdapter.requests, hasLength(2));
      await session.close(tester);
    },
  );

  for (final locale in ['en', 'fr', 'ar']) {
    testWidgets('missing covers retain their card layout in $locale', (
      tester,
    ) async {
      final session = _Session(
        root,
        CoverAdapter((_) => throw StateError('unexpected download')),
      );
      await session.mount(tester, const ExplorePage(), locale: locale);
      final placeholder = find.byIcon(Icons.landscape_outlined);
      await _until(tester, placeholder);
      final ratio = find.descendant(
        of: find.byType(RemoteTripCard),
        matching: find.byType(AspectRatio),
      );
      expect(tester.widget<AspectRatio>(ratio).aspectRatio, 16 / 9);
      expect(
        Directionality.of(tester.element(placeholder)),
        locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(tester.takeException(), isNull);
      await session.close(tester);
    });
  }

  testWidgets(
    'trip, reservation and shared trip details reuse the listing cover',
    (tester) async {
      final url = coverUri('djanet').toString();
      final imageAdapter = CoverAdapter(
        (_) => coverResponse(coverPng(230, 152, 32)),
      );
      final session = _Session(root, imageAdapter, url: url);
      await session.mount(tester, const ExplorePage());
      await _until(tester, _paintedCover);
      session.connected = false;
      await session.connection.check();
      for (final page in [
        const TripDetailsPage(tripId: _tripId),
        const ReservationDetailsPage(reservationId: 'reservation'),
        const SharedTripPage(tripId: _tripId),
      ]) {
        await session.mount(tester, page);
        await _until(tester, _paintedCover);
        expect(find.text('Djanet and the Tassili'), findsWidgets);
        expect(imageAdapter.requests, hasLength(1));
      }
      await session.close(tester);
    },
  );
}

class _Session {
  _Session(
    Directory root,
    CoverAdapter adapter, {
    this.url,
    this.connected = true,
    String account = 'first',
  }) {
    database = LocalCacheDatabase(
      NativeDatabase(File('${root.path}/snapshots.db')),
    );
    connection = ConnectivityService(
      initialStatus: connected
          ? SafraConnection.online
          : SafraConnection.offline,
      checkInterfaces: () async => [
        connected ? ConnectivityResult.wifi : ConnectivityResult.none,
      ],
      checkBackend: () async => connected,
    );
    images = Dio()..httpClientAdapter = adapter;
    final cache = TripCoverCache(
      client: images,
      store: TripCoverDiskStore(() async => Directory('${root.path}/covers')),
    );
    api = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8067/api/v1'))
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            paths.add(request.path);
            handler.resolve(
              Response(
                requestOptions: request,
                data: tripPage(url),
                statusCode: 200,
              ),
            );
          },
        ),
      );
    container = ProviderContainer(
      overrides: [
        localCacheDatabaseProvider.overrideWithValue(database),
        connectivityServiceProvider.overrideWithValue(connection),
        offlineAccountProvider.overrideWithValue(
          OfflineAccount(account, 'traveler'),
        ),
        tripCoverCacheProvider.overrideWithValue(cache),
        dioProvider.overrideWithValue(api),
        myReservationsProvider.overrideWith((_) async => []),
        tripDetailsProvider(_tripId).overrideWith(
          (_) async => Trip.fromJson({
            ...tripJson(),
            'media': [
              {'file_id': 'cover-asset', 'url': url, 'is_cover': true},
            ],
          }),
        ),
        reservationDetailsProvider('reservation').overrideWith(
          (_) async => ReservationDetails.fromJson({
            'id': 'reservation',
            'reference_code': 'FIXTURE',
            'status': 'rejected',
            'seat_count': 1,
            'submitted_at': '2026-12-01T08:00:00Z',
            'next_action': 'See trip details.',
            'trip': {...tripJson(), 'cover_image_url': url},
          }),
        ),
      ],
    );
    addTearDown(_dispose);
  }

  final String? url;
  bool connected;
  late final LocalCacheDatabase database;
  late final ConnectivityService connection;
  late final ProviderContainer container;
  late final Dio api;
  late final Dio images;
  final paths = <String>[];
  final boundary = GlobalKey();
  bool _disposed = false;

  Future<void> mount(
    WidgetTester tester,
    Widget page, {
    String locale = 'en',
    bool capture = false,
  }) async {
    var theme = buildSafraTheme();
    if (capture && !_fontsLoaded) {
      await tester.runAsync(() async {
        final font = FontLoader('Issue67Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'));
        final icons = FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
        await Future.wait([font.load(), icons.load()]);
      });
      _fontsLoaded = true;
    }
    if (capture) {
      theme = theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: 'Issue67Inter'),
      );
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme,
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (context, ref, _) => Column(
                children: [
                  SafraOfflineBanner(
                    status: ref.watch(connectionStatusProvider),
                  ),
                  Expanded(child: page),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(_dispose);
  }

  Future<void> _dispose() async {
    if (_disposed) return;
    _disposed = true;
    container.dispose();
    connection.dispose();
    api.close(force: true);
    images.close(force: true);
    await database.close();
  }
}

bool _fontsLoaded = false;

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  if (_captureDirectory.isEmpty) return;
  await tester.pump();
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await Directory(_captureDirectory).create(recursive: true);
      await File('$_captureDirectory/$name.png')
          .writeAsBytes(bytes.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}
