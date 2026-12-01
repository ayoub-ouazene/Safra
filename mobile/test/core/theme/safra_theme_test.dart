import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/core/widgets/safra_logo.dart';
import 'package:mobile/core/widgets/safra_page_header.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the official header asset paints both Safra brand colors', () async {
    final logo = await vg.loadPicture(
      const SvgAssetLoader('assets/branding/safra_full_logo.svg'),
      null,
    );
    final image = await logo.picture.toImage(144, 94);
    try {
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      var tealPixels = 0;
      var goldPixels = 0;
      for (var i = 0; i < bytes.lengthInBytes; i += 4) {
        final red = bytes.getUint8(i);
        final green = bytes.getUint8(i + 1);
        final blue = bytes.getUint8(i + 2);
        if (bytes.getUint8(i + 3) < 200) continue;
        if (green > red + 45 && green > blue) tealPixels++;
        if (red > blue + 80 && green > blue + 45) goldPixels++;
      }
      expect(tealPixels, greaterThan(100));
      expect(goldPixels, greaterThan(100));
    } finally {
      image.dispose();
      logo.picture.dispose();
    }
  });

  testWidgets('renders the English Safra welcome foundation', (tester) async {
    final tokens = TokenStorage(const FlutterSecureStorage());
    final gate = SessionGate(
      tokens,
      AuthRepository(Dio(), tokens),
      checkOnStart: false,
    )..setStateForTest(SessionState.guest);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionGateProvider.overrideWithValue(gate)],
        child: const SafraApp(),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(gate.dispose);

    expect(
      find.text('Discover and share your next expedition'),
      findsOneWidget,
    );
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
  });

  testWidgets('stacked header keeps title centered and uses the new brand', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SafraPageHeader(title: 'Reservation Details', showBack: true),
        ),
      ),
    );
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Reservation Details'), findsOneWidget);
    final logo = tester.widget<SafraLogo>(find.byType(SafraLogo));
    expect(logo.size, greaterThan(34));
    expect(find.byType(SvgPicture), findsOneWidget);
  });
}
