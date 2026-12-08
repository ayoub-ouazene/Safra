import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/core/theme/safra_colors.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/announcement_models.dart';
import 'package:mobile/data/models/notification_models.dart';
import 'package:mobile/features/announcements/trip_announcements_page.dart';
import 'package:mobile/features/notifications/notifications_page.dart';
import 'package:mobile/providers/announcement_providers.dart';
import 'package:mobile/providers/notification_providers.dart';
import 'package:mobile/providers/offline_cache_providers.dart';

import '../support/offline_test_overrides.dart';

class _Inbox extends NotificationsRepository {
  _Inbox() : super(Dio());
  final read = <String>{};
  int listCalls = 0;
  @override
  Future<List<AppNotification>> list({bool unreadOnly = false}) async {
    listCalls++;
    return [
    for (final id in ['one', 'two'])
      AppNotification(
        id: id,
        notificationType: 'reservation_submitted',
        title: id,
        body: 'Request',
        createdAt: DateTime.utc(2026),
        readAt: read.contains(id) ? DateTime.utc(2026) : null,
        relatedReservationId: 'request',
      ),
    ];
  }
  @override
  Future<AppNotification> markRead(String id) async {
    read.add(id);
    return (await list()).firstWhere((n) => n.id == id);
  }

  @override
  Future<int> markAllRead() async {
    read.addAll(['one', 'two']);
    return 1;
  }
}

void main() {
  testWidgets(
    'agency inbox marks read, updates its badge, and opens the agency request',
    (tester) async {
      final repository = _Inbox();
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const AgencyAlertsPage()),
          GoRoute(
            path: '/agency/reservations/request',
            builder: (_, _) => const Scaffold(body: Text('Request details')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsRepositoryProvider.overrideWithValue(repository),
            ...offlineTestOverrides(),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsPage), findsOneWidget);
      expect(find.text('Unread'), findsNWidgets(2));
      expect(find.text('2'), findsWidgets);
      await tester.tap(find.text('one'));
      await tester.pumpAndSettle();
      expect(find.text('Request details'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('Unread'), findsOneWidget);
      expect(find.text('1'), findsWidgets);
      await tester.tap(find.text('Mark all as read'));
      await tester.pumpAndSettle();
      expect(find.text('Unread'), findsNothing);
      expect(find.text('1'), findsNothing);
      expect(repository.read, {'one', 'two'});
    },
  );
  testWidgets('announcements require a trip and never show demo updates', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: TripAnnouncementsPage())),
    );
    expect(find.textContaining('Open announcements from'), findsOneWidget);
    expect(find.text('Important Notice'), findsNothing);
  });

  testWidgets('announcement failure retries and shows authorized result', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tripAnnouncementsProvider('trip').overrideWith((ref) async {
            if (attempts++ == 0) throw StateError('offline');
            return [
              TripAnnouncement(
                id: 'announcement',
                tripId: 'trip',
                title: 'Agency update',
                body: 'Live response',
                isUrgent: true,
                publishedAt: DateTime.utc(2026),
              ),
            ];
          }),
        ],
        child: const MaterialApp(home: TripAnnouncementsPage(tripId: 'trip')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be loaded'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Agency update'), findsOneWidget);
    expect(find.text('Live response'), findsOneWidget);
  });

  testWidgets(
    'inbox renders loading then empty without fallback notifications',
    (tester) async {
      final result = Completer<List<AppNotification>>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationsProvider.overrideWith((ref) => result.future),
          ],
          child: const MaterialApp(home: NotificationsPage()),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      result.complete([]);
      await tester.pumpAndSettle();
      expect(find.text('You have no notifications yet.'), findsOneWidget);
      expect(find.text('Reservation Confirmed'), findsNothing);
    },
  );

  testWidgets('loaded inbox stays visible while it refreshes', (tester) async {
    final first = AppNotification(
      id: 'first',
      notificationType: 'reservation_submitted',
      title: 'First agency request',
      body: 'Waiting for review',
      createdAt: DateTime.utc(2026),
    );
    final second = AppNotification(
      id: 'second',
      notificationType: 'reservation_submitted',
      title: 'Second agency request',
      body: 'New request',
      createdAt: DateTime.utc(2026),
    );
    final pending = Completer<List<AppNotification>>();
    var calls = 0;
    final container = ProviderContainer(overrides: [
      notificationsProvider.overrideWith((ref) {
        calls++;
        return calls == 1 ? Future.value([first]) : pending.future;
      }),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: NotificationsPage()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('First agency request'), findsOneWidget);
    container.invalidate(notificationsProvider);
    await tester.pump();
    expect(find.text('First agency request'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    pending.complete([second]);
    await tester.pumpAndSettle();
    expect(find.text('First agency request'), findsNothing);
    expect(find.text('Second agency request'), findsOneWidget);
  });

  testWidgets('pull-to-refresh makes one inbox request', (tester) async {
    final repository = _Inbox();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...offlineTestOverrides(),
          notificationsRepositoryProvider.overrideWith((ref) {
            ref.watch(cacheCollectionRevisionProvider('notifications'));
            return repository;
          }),
        ],
        child: const MaterialApp(home: NotificationsPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.listCalls, 1);
    await tester.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh();
    await tester.pumpAndSettle();
    expect(repository.listCalls, 2);
    expect(find.text('one'), findsOneWidget);
  });

  testWidgets('unread notifications use a highlighted surface', (tester) async {
    final items = [
      AppNotification(
        id: 'unread',
        notificationType: 'trip_announcement',
        title: 'Unread agency update',
        body: 'New information',
        createdAt: DateTime.utc(2026),
      ),
      AppNotification(
        id: 'read',
        notificationType: 'trip_announcement',
        title: 'Read agency update',
        body: 'Earlier information',
        createdAt: DateTime.utc(2026),
        readAt: DateTime.utc(2026),
      ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationsProvider.overrideWith((ref) async => items)],
        child: const MaterialApp(home: NotificationsPage()),
      ),
    );
    await tester.pump();
    final unreadSurface = find
        .ancestor(
          of: find.text('Unread agency update'),
          matching: find.byType(Material),
        )
        .first;
    final readSurface = find
        .ancestor(
          of: find.text('Read agency update'),
          matching: find.byType(Material),
        )
        .first;
    expect(
      tester.widget<Material>(unreadSurface).color,
      SafraColors.infoSurface,
    );
    expect(tester.widget<Material>(readSurface).color, Colors.white);
  });

  testWidgets('notification branding and action follow RTL layout', (
    tester,
  ) async {
    final item = AppNotification(
      id: 'rtl',
      notificationType: 'reservation_confirmed',
      title: 'Reservation confirmed',
      body: 'Your reservation is confirmed.',
      createdAt: DateTime.utc(2026),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationsProvider.overrideWith((ref) async => [item]),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: NotificationsPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.image(const AssetImage('assets/branding/small_brand.png')),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    expect(find.text('Unread'), findsOneWidget);
  });

  testWidgets('inbox failure offers retry', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationsProvider.overrideWith((ref) async {
            if (attempts++ == 0) throw StateError('offline');
            return [];
          }),
        ],
        child: const MaterialApp(home: NotificationsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('You have no notifications yet.'), findsOneWidget);
  });
}
