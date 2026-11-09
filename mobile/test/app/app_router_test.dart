import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/features/auth/domain/auth_session.dart';

void main() {
  testWidgets('signed-out users are redirected to login for traveler routes', (
    tester,
  ) async {
    final router = createAppRouter();
    await _pumpRouter(tester, router, SafraRoutes.explore);

    expect(router.routeInformationProvider.value.uri.path, SafraRoutes.login);
  });

  testWidgets('traveler routes remain inaccessible to agency owners', (
    tester,
  ) async {
    final router = createAppRouter(session: const AuthSession.agencyOwner());
    await _pumpRouter(tester, router, SafraRoutes.explore);

    expect(router.routeInformationProvider.value.uri.path, '/agency');
  });

  testWidgets('traveler shell exposes the four approved destinations', (
    tester,
  ) async {
    final router = createAppRouter(session: const AuthSession.traveler());
    await _pumpRouter(tester, router, SafraRoutes.explore);

    expect(find.text('Explore'), findsWidgets);
    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Alerts'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}

Future<void> _pumpRouter(
  WidgetTester tester,
  GoRouter router,
  String location,
) async {
  await tester.pumpWidget(_RouterHost(router: router));
  router.go(location);
  await tester.pumpAndSettle();
}

final class _RouterHost extends StatelessWidget {
  const _RouterHost({required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(routerConfig: router);
}
