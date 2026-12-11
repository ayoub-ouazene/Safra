import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/providers/api_providers.dart';

import '../support/offline_test_overrides.dart';

void main() {
  testWidgets('filter page is reachable and uses the approved categories', (
    tester,
  ) async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {
                'items': <dynamic>[],
                'total': 0,
                'limit': 1,
                'offset': 0,
                'min_price_dzd': null,
                'max_price_dzd': null,
                'has_more': false,
              },
            ),
          );
        },
      ),
    );
    final gate = SessionGate(
      const TokenStorage(FlutterSecureStorage()),
      AuthRepository(Dio(), const TokenStorage(FlutterSecureStorage())),
      checkOnStart: false,
    )..setStateForTest(SessionState.traveler);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          sessionGateProvider.overrideWithValue(gate),
          ...offlineTestOverrides(),
        ],
        child: const SafraApp(),
      ),
    );
    expect(find.text('Explore Algeria'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byTooltip('Filter trips'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Filter trips'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Filter Trips'), findsOneWidget);
    expect(find.text('Sahara'), findsOneWidget);
    expect(find.text('Camping'), findsOneWidget);
    expect(find.text('Recommended by Safra'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Sort Trips'),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sort Trips'), findsOneWidget);
  });
}
