import 'package:flutter/material.dart';
import 'package:mobile/features/profile/profile_identity_card.dart';
import 'package:mobile/features/profile/profile_photo_editor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/features/agency/agency_provider.dart';

import '../../support/session_backend.dart';
import '../../support/offline_test_overrides.dart';

void main() {
  testWidgets('Profile tab reads the owner, retries, cancels and saves edits', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(480, 1800);
    addTearDown(tester.view.reset);
    var profile = <String, dynamic>{
      'agency_id': 'agency',
      'agency_name': 'Atlas',
      'contact_phone_e164': '+213555123456',
      'verification_status': 'unverified',
      'city': 'Algiers',
      'contact_email': 'atlas@example.com',
      'address_text': 'Station road',
      'description': 'Guided trips',
      'website_url': 'https://example.com',
    };
    var offline = false;
    var rejectSave = false;
    final backend = SessionBackend(
      (request) {
        expect(request.headers['Authorization'], 'Bearer access');
        if (request.path == '/auth/session') {
          return (
            200,
            {
              'user_id': 'owner',
              'account_type': 'agency_owner',
              'account_status': 'active',
            },
          );
        }
        if (request.path == '/agency/trips') return (200, []);
        if (request.path == '/agency/me') {
          if (offline) return (503, {});
          if (request.method == 'PATCH') {
            if (rejectSave) {
              return (
                422,
                {
                  'error': {'message': 'Invalid company details'},
                },
              );
            }
            profile = {...profile, ...request.data as Map<String, dynamic>};
          }
          return (200, profile);
        }
        return (404, {});
      },
      stored: {
        'safra.access_token': 'access',
        'safra.refresh_token': 'refresh',
      },
    );
    final container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(backend.client),
        ...offlineTestOverrides(),
      ],
    );
    addTearDown(() {
      container.dispose();
      backend.client.close();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SafraApp()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    for (final value in [
      'Atlas',
      'Algiers',
      'Guided trips',
      'Station road',
      'https://example.com',
    ]) {
      expect(find.text(value), findsOneWidget);
    }
    final card = find.byType(ProfileIdentityCard);
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('atlas@example.com')),
      findsOneWidget,
    );
    final editor = tester.widget<ProfilePhotoEditor>(
      find.descendant(of: card, matching: find.byType(ProfilePhotoEditor)),
    );
    expect(editor.agency, isTrue);
    await tester.tap(
      find.descendant(
        of: card,
        matching: find.byIcon(Icons.camera_alt_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
    Navigator.of(tester.element(find.byIcon(Icons.photo_library_outlined)))
        .pop();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sign out'), findsNothing);
    offline = true;
    container.invalidate(agencyProfileProvider);
    await tester.pumpAndSettle();
    expect(find.text('Atlas'), findsOneWidget);
    offline = false;
    Future<void> openEditor() async {
      await tester.tap(find.text('Change information'));
      await tester.pumpAndSettle();
      expect(
        container.read(appRouterProvider).state.uri.path,
        '/agency/profile/edit',
      );
    }

    Finder field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );
    await openEditor();
    expect(
      tester.widget<TextField>(field('Agency name')).controller!.text,
      'Atlas',
    );
    expect(
      tester.widget<TextField>(field('Address')).controller!.text,
      'Station road',
    );
    await tester.enterText(field('Agency name'), 'Unsaved');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Atlas'), findsOneWidget);
    expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    await openEditor();
    await tester.enterText(field('Agency name'), '');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Enter Agency name'), findsOneWidget);
    await tester.enterText(field('Agency name'), 'Atlas Updated');
    await tester.enterText(field('City'), 'Oran');
    rejectSave = true;
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(field('City'), findsOneWidget);
    rejectSave = false;
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(
      container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri
          .path,
      '/agency/profile',
    );
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Atlas Updated'), findsOneWidget);
    expect(find.text('Oran'), findsOneWidget);
    expect(profile['contact_phone_e164'], '+213555123456');
  });
}
