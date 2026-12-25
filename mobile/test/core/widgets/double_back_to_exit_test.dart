import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/core/widgets/double_back_to_exit.dart';
import '../../../lib/l10n/app_localizations.dart';

Widget _app({Object? resetKey, Widget? child}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: DoubleBackToExit(
    resetKey: resetKey,
    child: child ?? const Scaffold(body: Text('Home')),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<MethodCall> exits;

  setUp(() {
    exits = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemNavigator.pop') exits.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('Android root requires two back presses within two seconds', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(exits, isEmpty);
    expect(find.text('Press back again to exit Safra'), findsOneWidget);
    await tester.binding.handlePopRoute();
    expect(exits, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the exit hint replaces existing queued snackbars', (
    tester,
  ) async {
    late BuildContext home;
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: Builder(
            builder: (context) {
              home = context;
              return const Text('Home');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(home)
      ..showSnackBar(const SnackBar(content: Text('Older message')))
      ..showSnackBar(const SnackBar(content: Text('Queued message')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Older message'), findsNothing);
    expect(find.text('Queued message'), findsNothing);
    expect(find.text('Press back again to exit Safra'), findsOneWidget);
    expect(exits, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a back press after the timeout starts a fresh confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 3));
    await tester.binding.handlePopRoute();
    expect(exits, isEmpty);
    await tester.binding.handlePopRoute();
    expect(exits, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('pushed screens pop normally and clear root confirmation', (
    tester,
  ) async {
    late BuildContext home;
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: Builder(
            builder: (context) {
              home = context;
              return const Text('Home');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    Navigator.of(home).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const DoubleBackToExit(child: Scaffold(body: Text('Details'))),
      ),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(exits, isEmpty);
    await tester.binding.handlePopRoute();
    expect(exits, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('back dismisses dialogs before arming root exit', (tester) async {
    late BuildContext home;
    await tester.pumpWidget(
      _app(
        child: Scaffold(
          body: Builder(
            builder: (context) {
              home = context;
              return const Text('Home');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    showDialog<void>(
      context: home,
      builder: (_) => const AlertDialog(content: Text('Dialog')),
    );
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Dialog'), findsNothing);
    expect(find.text('Press back again to exit Safra'), findsNothing);
    expect(exits, isEmpty);
    await tester.binding.handlePopRoute();
    expect(exits, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('changing the selected root tab clears confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(_app(resetKey: 0));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpWidget(_app(resetKey: 1));
    await tester.pump();
    await tester.binding.handlePopRoute();
    expect(exits, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('backgrounding the app clears confirmation', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.binding.handlePopRoute();
    expect(exits, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('iOS back handling does not show Android exit confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Press back again to exit Safra'), findsNothing);
    expect(exits, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
