import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/widgets/push_setting_tile.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';
import 'package:mobile/features/notifications/push_controller.dart';

import '../support/session_backend.dart';

class _DiagnosticPushController extends PushController {
  _DiagnosticPushController(SessionGate gate)
    : super(gate, NotificationsRepository(Dio()), null, (
        _, {
        includeNotifications = true,
      }) {});

  @override
  String? get testToken => 'debug-test-token';

  @override
  bool get enabled => true;

  @override
  bool get available => true;
}

void main() {
  test('Firebase token diagnostic is excluded from release mode', () {
    expect(showPushTestToken(debugBuild: false, token: 'token'), isFalse);
    expect(showPushTestToken(debugBuild: true, token: null), isFalse);
    expect(showPushTestToken(debugBuild: true, token: 'token'), isTrue);
  });

  testWidgets('debug diagnostic shares the push tile without replacing toggle', (
    tester,
  ) async {
    final backend = SessionBackend((_) => (404, {}));
    final gate = SessionGate(
      backend.client,
      AuthRepository(backend.client),
      checkOnStart: false,
    )..setStateForTest(SessionState.traveler);
    final controller = _DiagnosticPushController(gate);
    addTearDown(() {
      gate.dispose();
      backend.client.close();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [pushControllerProvider.overrideWith((ref) => controller)],
        child: const MaterialApp(home: Scaffold(body: PushSettingTile())),
      ),
    );
    expect(find.byType(SwitchListTile), findsOneWidget);
    expect(find.text('Push notifications'), findsOneWidget);
    expect(find.text('Copy Firebase test token'), findsOneWidget);
  });
}
