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

void main() {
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
