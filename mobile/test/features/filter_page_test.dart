import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/providers/api_providers.dart';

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
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: const SafraApp(),
      ),
    );
    await tester.tap(find.text('Explore trips'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.scrollUntilVisible(find.text('All filters'), 200);
    await tester.tap(find.text('All filters'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Filter Trips'), findsOneWidget);
    expect(find.text('Sahara'), findsOneWidget);
    expect(find.text('Camping'), findsOneWidget);
    expect(find.text('Recommended by Safra'), findsNothing);
    await tester.scrollUntilVisible(find.text('Sort Trips'), 280);
    expect(find.text('Sort Trips'), findsOneWidget);
  });
}
