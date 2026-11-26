import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/app_router.dart';

void main() {
  test('registers the Agency routes with GoRouter', () {
    final router = buildAppRouter();
    final paths = router.configuration.routes
        .whereType<GoRoute>()
        .map((route) => route.path)
        .toSet();

    expect(
      paths,
      containsAll(<String>{
        '/agency',
        '/agency/trips',
        '/agency/trips/new',
        '/agency/profile',
        '/agency/alerts',
        '/agency/trips/:tripId/requests',
        '/agency/trips/:tripId/form',
        '/agency/trips/:tripId/participants',
        '/agency/trips/:tripId/waiting-list',
        '/agency/trips/:tripId/announcements',
        '/agency/trips/:tripId/media',
      }),
    );
  });
}
