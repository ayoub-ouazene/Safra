import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/features/payment/payment_pages.dart';

void main() {
  testWidgets('traveler payment preview navigates through its first screens', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/traveler/payment/method?trip_title=Test%20trek&amount=20000&seats=2',
      routes: [
        GoRoute(
          path: '/traveler',
          builder: (_, _) => const Scaffold(body: Text('Reservations')),
        ),
        GoRoute(
          path: PaymentRoutes.method,
          builder: (_, state) =>
              PaymentMethodPage(data: PaymentFlowData.fromUri(state.uri)),
        ),
        GoRoute(
          path: PaymentRoutes.awaiting,
          builder: (_, state) =>
              PaymentAwaitingPage(data: PaymentFlowData.fromUri(state.uri)),
        ),
        GoRoute(
          path: PaymentRoutes.processing,
          builder: (_, state) =>
              PaymentProcessingPage(data: PaymentFlowData.fromUri(state.uri)),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Test trek'), findsOneWidget);
    await tester.tap(find.text('Continue to payment conditions'));
    await tester.pumpAndSettle();
    expect(find.text('Your place is on hold'), findsOneWidget);

    await tester.tap(find.text('Pay now'));
    await tester.pumpAndSettle();
    expect(find.text('Opening secure checkout'), findsOneWidget);
    expect(
      find.text(
        'This prototype does not open a checkout or collect card details.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Return to reservation'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/traveler');
  });

  testWidgets('agency can preview Chargily connection from trip settings', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/agency/trips/test/payment-settings',
      routes: [
        GoRoute(
          path: '/agency/trips/:tripId/payment-settings',
          builder: (_, state) => AgencyPaymentSettingsPage(
            tripId: state.pathParameters['tripId']!,
          ),
        ),
        GoRoute(
          path: PaymentRoutes.agencyConnection,
          builder: (_, _) => const AgencyPaymentConnectionPage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Connect Chargily account'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'merchant-preview');
    await tester.enterText(fields.at(1), 'credential-preview');
    await tester.tap(find.text('Connect account'));
    await tester.pumpAndSettle();

    expect(
      router.routeInformationProvider.value.uri.path,
      endsWith('/payment-settings'),
    );
    expect(find.text('Available'), findsOneWidget);
  });
}
