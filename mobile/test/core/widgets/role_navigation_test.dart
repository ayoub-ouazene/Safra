import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/widgets/safra_bottom_bar.dart';
import 'package:mobile/core/widgets/safra_logo.dart';
import 'package:mobile/core/widgets/safra_page_header.dart';
import 'package:mobile/core/widgets/traveler_bottom_bar.dart';
import 'package:mobile/features/agency/presentation/agency_design.dart';

void main() {
  testWidgets(
    'role tabs share bounds above the device inset and keep their destinations',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 30);
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', redirect: (_, _) => '/agency'),
          for (final path in [
            '/agency',
            '/agency/trips',
            '/agency/alerts',
            '/agency/profile',
            '/traveler',
          ])
            GoRoute(
              path: path,
              builder: (_, state) {
                final agency = state.uri.path.startsWith('/agency');
                final index = agency
                    ? [
                        '/agency',
                        '/agency/trips',
                        '/agency/alerts',
                        '/agency/profile',
                      ].indexOf(state.uri.path)
                    : int.parse(state.uri.queryParameters['tab'] ?? '0');
                return Scaffold(
                  bottomNavigationBar: agency
                      ? AgencyBottomBar(currentIndex: index)
                      : TravelerBottomBar(selectedIndex: index),
                );
              },
            ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      await tester.pumpAndSettle();
      Rect bounds() => tester.getRect(find.byType(NavigationBar));
      final agencyBounds = bounds();
      expect(agencyBounds.height, 62);
      expect(agencyBounds.left, closeTo(20, 2));
      expect(agencyBounds.bottom, closeTo(770, 2));
      for (final (label, path) in [
        ('Trips', '/agency/trips'),
        ('Alerts', '/agency/alerts'),
        ('Profile', '/agency/profile'),
        ('Home', '/agency'),
      ]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(router.routerDelegate.currentConfiguration.uri.path, path);
      }
      router.go('/traveler');
      await tester.pumpAndSettle();
      for (final (index, label) in [
        'Explore',
        'Bookings',
        'Alerts',
        'Profile',
      ].indexed) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(
          router.routerDelegate.currentConfiguration.uri.queryParameters['tab'],
          '$index',
        );
        expect(
          tester
              .widget<SafraBottomBar>(find.byType(SafraBottomBar))
              .selectedIndex,
          index,
        );
        expect(bounds(), agencyBounds);
      }
    },
  );

  testWidgets('the Safra logo returns to Explore without stacking pages', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/traveler',
      routes: [
        GoRoute(
          path: '/traveler',
          builder: (_, _) => Scaffold(
            appBar: const SafraPageAppBar(title: 'Explore', showBack: false),
            body: const Text('Explore page'),
          ),
          routes: [
            GoRoute(
              path: 'details',
              builder: (_, _) => const Scaffold(
                appBar: SafraPageAppBar(title: 'Trip details'),
                body: Text('Trip details page'),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(SafraLogo));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/traveler');
    expect(router.canPop(), isFalse);

    await tester.tap(find.byType(SafraLogo));
    await tester.pumpAndSettle();
    expect(router.canPop(), isFalse);

    router.push('/traveler/details');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SafraLogo));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/traveler');
    expect(router.canPop(), isFalse);
  });
}
