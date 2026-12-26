import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/locale_controller.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/features/notifications/push_controller.dart';
import 'package:mobile/features/reminders/push_reminder_history.dart';
import 'package:mobile/features/reminders/reminder_host.dart';
import 'package:mobile/features/reminders/reminder_service.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/offline_test_overrides.dart';
import '../../support/session_backend.dart';

class _Push extends Fake with ChangeNotifier implements PushController {
  _Push(this.result);
  final PushToggleResult result;
  int requests = 0;
  int settings = 0;

  @override
  bool canPromptFor(String userId) => userId == 'account';

  @override
  Future<PushToggleResult> setEnabled(bool value) async {
    expect(value, isTrue);
    requests++;
    return result;
  }

  @override
  Future<void> enableThroughSettings(String userId) async {
    settings++;
  }
}

void main() {
  test('the 48-hour cooldown and opt-out belong to one account', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = PushReminderHistory(prefs, 'one');
    final now = DateTime.utc(2026, 12, 26);
    expect(first.due(now), isTrue);
    await first.defer(now);
    final restored = PushReminderHistory(prefs, 'one');
    expect(restored.due(now.add(const Duration(hours: 47))), isFalse);
    expect(restored.due(now.add(const Duration(hours: 48))), isTrue);
    await restored.disable();
    expect(first.due(now.add(const Duration(days: 100))), isFalse);
    expect(PushReminderHistory(prefs, 'two').due(now), isTrue);
  });

  for (final agency in [false, true]) {
    testWidgets(
      'push opt-in requires a tap for ${agency ? 'agencies' : 'travelers'}',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final push = _Push(
          agency ? PushToggleResult.permissionDenied : PushToggleResult.enabled,
        );
        final backend = SessionBackend(
          (request) => switch (request.path) {
            '/auth/session' => (
              200,
              {
                'account_type': agency ? 'agency_owner' : 'traveler',
                'account_status': 'active',
                'user_id': 'account',
              },
            ),
            '/me/reminders/claim' => (200, {'message': null}),
            '/me/reminders/preferences' => (200, {'tips_enabled': true}),
            _ => (404, null),
          },
          stored: {
            'safra.access_token': 'access',
            'safra.refresh_token': 'refresh',
          },
        );
        final container = ProviderContainer(
          overrides: [
            apiClientProvider.overrideWithValue(backend.client),
            sharedPreferencesProvider.overrideWithValue(prefs),
            pushControllerProvider.overrideWith((_) => push),
            ...offlineTestOverrides(),
          ],
        );
        final path = agency ? '/agency' : '/traveler';
        final router = GoRouter(
          initialLocation: path,
          navigatorKey: container.read(reminderNavigatorKeyProvider),
          observers: [container.read(reminderNavigationObserverProvider)],
          routes: [GoRoute(path: path, builder: (_, _) => const Scaffold())],
        );
        addTearDown(() {
          router.dispose();
          container.dispose();
          backend.client.close();
        });
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (_, child) =>
                  ReminderHost(router: router, ready: true, child: child!),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(push.requests, 0);
        expect(
          PushReminderHistory(prefs, 'account').due(DateTime.now()),
          isFalse,
        );
        await tester.tap(find.text('Enable notifications'));
        await tester.pumpAndSettle();
        expect(push.requests, 1);
        if (agency) {
          await tester.tap(find.text('Device settings'));
          await tester.pumpAndSettle();
          expect(push.settings, 1);
        }
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Enable notifications'), findsNothing);
      },
    );
  }
}
