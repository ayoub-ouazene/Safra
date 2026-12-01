import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/data/repositories/auth_repository.dart';

void main() {
  SessionGate gate(SessionState state) {
    final tokens = TokenStorage(const FlutterSecureStorage());
    return SessionGate(
      tokens,
      AuthRepository(Dio(), tokens),
      checkOnStart: false,
    )..setStateForTest(state);
  }

  testWidgets('guest is redirected from every traveler page to login', (
    tester,
  ) async {
    final session = gate(SessionState.guest);
    final router = buildAppRouter(session);
    addTearDown(() {
      router.dispose();
      session.dispose();
    });
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    for (final path in [
      '/traveler',
      '/traveler/filters',
      '/traveler/trip-details?trip_id=trip',
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/login');
    }
  });

  testWidgets('logout leaves a protected page for sign-in', (tester) async {
    final session = gate(SessionState.traveler);
    final router = buildAppRouter(session);
    addTearDown(() {
      router.dispose();
      session.dispose();
    });
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    session.signedOut();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets(
    'server outage retains guarded session; active traveler may enter',
    (tester) async {
      final session = gate(SessionState.unavailable);
      final router = buildAppRouter(session);
      addTearDown(() {
        router.dispose();
        session.dispose();
      });
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      router.go('/traveler');
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/session');
      session.setStateForTest(SessionState.traveler);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/traveler');
    },
  );
}
