import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';
import 'package:mobile/features/memories/memories_repository.dart';
import 'package:mobile/features/memories/trip_memories_page.dart';
import 'package:mobile/features/notifications/notifications_page.dart';
import 'package:mobile/features/notifications/push_controller.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/api_providers.dart';

import '../support/offline_test_overrides.dart';

void main() {
  testWidgets('Drive gallery builds only nearby rows as the traveler scrolls', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 760);
    addTearDown(tester.view.reset);
    final dio = Dio();
    addTearDown(dio.close);
    var photoRequests = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final gallery = request.path.endsWith('/photos');
          if (gallery) photoRequests++;
          handler.resolve(
            Response(
              requestOptions: request,
              data: gallery
                  ? {
                      'photos': List.generate(
                        60,
                        (i) => {
                          'id': 'photo-$i',
                          'name': 'Photo $i',
                          'open_url': 'https://drive.google.com/file/d/$i/view',
                        },
                      ),
                    }
                  : {
                      'trip_id': 't',
                      'trip_title': 'Tikjda',
                      'folder_url':
                          'https://drive.google.com/drive/folders/test',
                      'access_status': 'public',
                      'published_at': '2026-12-22T08:00:00Z',
                    },
            ),
          );
        },
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...offlineTestOverrides(),
          memoriesRepositoryProvider.overrideWithValue(MemoriesRepository(dio)),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: TravelerTripMemoriesPage(tripId: 't'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final tiles = find.byIcon(Icons.image_outlined, skipOffstage: false);
    expect(tiles.evaluate().length, inInclusiveRange(1, 20));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(tiles.evaluate().length, inInclusiveRange(1, 20));
    expect(photoRequests, 1);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['en', 'fr', 'ar']) {
    testWidgets('$language memories notification opens the finished trip', (
      tester,
    ) async {
      final requests = <(String, String)>[];
      var read = false;
      Map<String, dynamic> notification() => {
        'id': 'memory-notice',
        'notification_type': 'trip_memories',
        'title': 'Trip memories are ready',
        'body': 'Tassili shared photos from Tikjda.',
        'created_at': '2026-12-22T08:00:00Z',
        'read_at': read ? '2026-12-22T09:00:00Z' : null,
        'related_trip_id': 'finished-trip',
      };
      final dio = Dio();
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            final key = (request.method, request.path);
            requests.add(key);
            if (key == ('PATCH', '/me/notifications/memory-notice/read')) {
              read = true;
            }
            final Object data = switch (key) {
              ('GET', '/me/notifications') => [notification()],
              ('PATCH', '/me/notifications/memory-notice/read') =>
                notification(),
              ('GET', '/trips/finished-trip/memories') => {
                'trip_id': 'finished-trip',
                'trip_title': 'Tikjda',
                'folder_url':
                    'https://drive.google.com/drive/folders/SafraTestOnly',
                'access_status': 'unchecked',
                'published_at': '2026-12-22T08:00:00Z',
                'message': 'Photos from the hike',
              },
              ('GET', '/trips/finished-trip/memories/photos') => {
                'photos': [],
                'gallery_available': false,
              },
              _ => throw StateError('Unexpected request $key'),
            };
            handler.resolve(Response(requestOptions: request, data: data));
          },
        ),
      );

      final locale = Locale(language);
      final l10n = lookupAppLocalizations(locale);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...offlineTestOverrides(),
            notificationsRepositoryProvider.overrideWithValue(
              NotificationsRepository(dio),
            ),
            memoriesRepositoryProvider.overrideWithValue(
              MemoriesRepository(dio),
            ),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const NotificationsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final notice = find.text(
        l10n.memoriesNotificationBody('Tassili', 'Tikjda'),
      );
      expect(notice, findsOneWidget);
      expect(
        Directionality.of(tester.element(notice)),
        language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      await tester.tap(notice);
      await tester.pumpAndSettle();
      expect(find.byType(TravelerTripMemoriesPage), findsOneWidget);
      expect(find.text('Photos from the hike'), findsOneWidget);
      expect(find.text(l10n.memoriesGalleryUnavailable), findsOneWidget);
      expect(
        requests,
        containsAllInOrder([
          ('PATCH', '/me/notifications/memory-notice/read'),
          ('GET', '/trips/finished-trip/memories'),
          ('GET', '/trips/finished-trip/memories/photos'),
        ]),
      );
    });
  }

  test('update and memories push targets retain their cache scopes', () {
    expect(
      pushAffectedCollections(SessionState.traveler, {
        'type': 'trip_updated',
        'trip_id': 'upcoming',
        'reservation_id': 'booking',
      }),
      {
        'notifications',
        'traveler_reservations',
        'traveler_reservation_detail',
        'public_trips',
        'public_trip_detail',
      },
    );
    expect(
      pushAffectedCollections(SessionState.traveler, {
        'type': 'trip_memories',
        'trip_id': 'finished',
      }),
      {
        'notifications',
        'traveler_reservations',
        'public_trips',
        'public_trip_detail',
      },
    );
  });
}
