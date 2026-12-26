import 'package:flutter_test/flutter_test.dart';

Future<void> advanceAuthAnimations(WidgetTester tester) async {
  for (var frame = 0; frame < 14; frame++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}
