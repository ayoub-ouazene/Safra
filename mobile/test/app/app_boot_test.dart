import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mobile/app/app.dart';
import 'package:mobile/core/config/app_config.dart';

void main() {
  testWidgets('Safra foundation boots', (tester) async {
    await tester.pumpWidget(
      ProviderScope(child: SafraApp(config: AppConfig.development)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Discover Algeria with Safra'), findsOneWidget);
  });
}
