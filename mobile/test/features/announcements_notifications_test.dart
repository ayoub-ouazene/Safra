import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/announcements/trip_announcements_page.dart';
import 'package:mobile/features/notifications/notifications_page.dart';

void main() {
  testWidgets('announcement page renders broadcast updates', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TripAnnouncementsPage()));
    expect(find.text('Trip Announcements'), findsOneWidget);
    expect(find.text('Important Notice'), findsOneWidget);
    expect(find.textContaining('Meeting point confirmed'), findsOneWidget);
  });

  testWidgets('notifications page renders inbox messages', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NotificationsPage()));
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Reservation Confirmed'), findsOneWidget);
    expect(find.text('Waiting List Update'), findsOneWidget);
  });
}
