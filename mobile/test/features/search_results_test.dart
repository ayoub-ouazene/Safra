import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:mobile/providers/api_providers.dart';

void main() {
  testWidgets('Explore search remains on the Explore page', (tester) async {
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
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: const SafraApp(),
      ),
    );
    await tester.tap(find.text('Explore trips'));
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
