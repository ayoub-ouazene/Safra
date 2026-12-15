import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_cubit.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/core/widgets/safra_logo.dart';
import 'package:mobile/data/models/notification_models.dart';
import 'package:mobile/data/repositories/auth_repository.dart';

import '../support/test_services.dart';

void main() {
  testWidgets('Explore search remains on the Explore page', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 38);
    addTearDown(tester.view.reset);
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'items': <dynamic>[],
              'total': 0,
              'limit': 20,
              'offset': 0,
              'min_price_dzd': null,
              'max_price_dzd': null,
              'has_more': false,
            },
          ),
        ),
      ),
    );
    final gate = SessionCubit(
      const TokenStorage(FlutterSecureStorage()),
      AuthRepository(Dio(), const TokenStorage(FlutterSecureStorage())),
      checkOnStart: false,
    )..setStateForTest(SessionState.traveler);
    await tester.pumpWidget(
      testTree(
        services: TestServices(
          dio: dio,
          sessionGate: gate,
          loadNotifications: () async => const <AppNotification>[],
        ),
        child: const SafraApp(),
      ),
    );
    expect(find.text('Explore Algeria'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Explore Algeria')).dy,
      greaterThanOrEqualTo(38),
    );
    expect(
      tester.getTopLeft(find.byType(SafraLogo)).dy,
      greaterThanOrEqualTo(38),
    );
    await tester.pump(const Duration(milliseconds: 350));

    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(TextField), findsWidgets);
    await tester.enterText(find.byType(TextField).first, 'Timimoun');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    expect(find.text('Explore Algeria'), findsOneWidget);
    expect(find.text('Search Results'), findsNothing);
  });
}
