import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/auth/login_page.dart';
import 'package:mobile/features/auth/password_recovery_app_links.dart';
import 'package:mobile/features/auth/password_recovery_navigation.dart';
import 'package:mobile/features/auth/password_recovery_pages.dart';
import 'package:mobile/features/welcome/welcome_page.dart';

import '../support/offline_test_overrides.dart';
import '../support/session_backend.dart';

const _host = 'safra-travel-dz.vercel.app';
final _token = List.filled(43, 'R').join();
final _secondToken = List.filled(43, 'S').join();

String _link(String token) => 'https://$_host/reset-password#token=$token';

class _NativeLinks {
  _NativeLinks([this._pending]) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'takeLink');
      final link = _pending;
      _pending = null;
      return {'host': _host, 'link': link};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  static const channel = PasswordRecoveryAppLinks.channel;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  String? _pending;

  Future<void> deliver(String link) async {
    _pending = link;
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('linkAvailable')),
      (_) {},
    );
  }
}

Future<ProviderContainer> _start(
  WidgetTester tester,
  SessionBackend backend, {
  SessionState session = SessionState.guest,
  String? initialPath,
}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 840);
  addTearDown(() {
    debugDefaultTargetPlatformOverride = null;
    tester.view.reset();
  });
  final gate =
      SessionGate(
        backend.client,
        AuthRepository(backend.client),
        checkOnStart: false,
      )..setStateForTest(
        session,
        session == SessionState.agency ? 'another-account' : null,
      );
  final container = ProviderContainer(
    overrides: [
      apiClientProvider.overrideWithValue(backend.client),
      sessionGateProvider.overrideWithValue(gate),
      ...offlineTestOverrides(),
    ],
  );
  addTearDown(() {
    container.dispose();
    gate.dispose();
    backend.client.close();
  });
  if (initialPath != null) container.read(appRouterProvider).go(initialPath);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const SafraApp()),
  );
  return container;
}

Future<void> _submit(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey('recovery-new-password')),
    'New Safra password',
  );
  await tester.enterText(
    find.byKey(const ValueKey('recovery-confirm-password')),
    'New Safra password',
  );
  final button = find.widgetWithText(ElevatedButton, 'Reset password');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  test('accepts exactly the verified HTTPS recovery URL and equivalent explicit port 443', () {
    for (final authority in [_host, '$_host:443']) {
      final link = parseRecoveryAppLink(
        'https://$authority/reset-password#token=$_token',
        trustedHost: _host,
      );
      expect(link, isNotNull);
      expect(link!.entry.takeToken(), _token);
      expect(link.entry.takeToken(), isNull);
      expect(link.fingerprint.toString(), isNot(contains(_token)));
    }
    expect(
      parseRecoveryAppLink(_link(_token), trustedHost: 'stage.example.org'),
      isNull,
    );
  });

  test(
    'rejects untrusted origins, malformed routes and ambiguous fragments',
    () {
      final links = [
        'http://$_host/reset-password#token=$_token',
        'https://example.org/reset-password#token=$_token',
        'https://$_host.example.org/reset-password#token=$_token',
        'https://$_host./reset-password#token=$_token',
        'https://$_host:444/reset-password#token=$_token',
        'https://someone@$_host/reset-password#token=$_token',
        'https://@$_host/reset-password#token=$_token',
        'https://$_host/#token=$_token',
        'https://$_host/downloads/safra.apk#token=$_token',
        'https://$_host/reset-password/#token=$_token',
        'https://$_host/reset-password?token=$_token#token=$_token',
        'https://$_host/reset-password?#token=$_token',
        'https://$_host/reset-password',
        'https://$_host/reset-password#token=',
        'https://$_host/reset-password#token=${_token.substring(1)}',
        'https://$_host/reset-password#token=${_token}a',
        'https://$_host/reset-password#token=${_token.substring(1)}+',
        'https://$_host/reset-password#token=%52${_token.substring(1)}',
        'https://$_host/reset-password#token=$_token&token=$_secondToken',
        'https://$_host/reset-password#other=value&token=$_token',
        'https://$_host/reset-password#token=$_token\n',
        ' https://$_host/reset-password#token=$_token',
      ];
      for (var index = 0; index < links.length; index++) {
        expect(
          parseRecoveryAppLink(links[index], trustedHost: _host),
          isNull,
          reason: 'case $index',
        );
      }
    },
  );

  testWidgets(
    'cold link waits for session restoration and leaves the token out of route state and logs',
    (tester) async {
      _NativeLinks(_link(_token));
      final backend = SessionBackend((_) => (500, null));
      final messages = <String>[];
      final originalDebugPrint = debugPrint;
      debugPrint = (message, {wrapWidth}) => messages.add(message ?? '');
      addTearDown(() => debugPrint = originalDebugPrint);
      final container = await _start(
        tester,
        backend,
        session: SessionState.checking,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ResetPasswordPage), findsNothing);
      container.read(sessionGateProvider).setStateForTest(SessionState.guest);
      await tester.pumpAndSettle();
      expect(find.byType(ResetPasswordPage), findsOneWidget);
      final route = container
          .read(appRouterProvider)
          .routeInformationProvider
          .value;
      expect(route.uri.toString(), isNot(contains(_token)));
      expect(route.state.toString(), isNot(contains(_token)));
      expect(messages.join('\n'), isNot(contains(_token)));
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
      expect(backend.requests, isEmpty);
    },
  );

  testWidgets(
    'foreground and background delivery do not duplicate the reset page',
    (tester) async {
      final native = _NativeLinks();
      final backend = SessionBackend((_) => (500, null));
      await _start(tester, backend);
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      await native.deliver(_link(_token));
      await tester.pumpAndSettle();
      expect(find.byType(ResetPasswordPage), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await native.deliver(_link(_token));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(
        find.byType(ResetPasswordPage, skipOffstage: false),
        findsOneWidget,
      );
      expect(backend.requests, isEmpty);
    },
  );

  testWidgets(
    'back from a current reset opens the latest queued link and only confirmation sends its token',
    (tester) async {
      final native = _NativeLinks();
      final backend = SessionBackend((request) {
        expect(request.path, '/auth/password-reset/confirm');
        expect(request.headers['Authorization'], isNull);
        expect(request.data, {
          'token': _secondToken,
          'new_password': 'New Safra password',
        });
        return (
          400,
          {
            'error': {'code': 'PASSWORD_RESET_TOKEN_INVALID'},
          },
        );
      });
      await _start(tester, backend);
      await tester.pumpAndSettle();
      await native.deliver(_link(_token));
      await tester.pumpAndSettle();
      await native.deliver(_link(_secondToken));
      await tester.pumpAndSettle();
      expect(
        find.byType(ResetPasswordPage, skipOffstage: false),
        findsOneWidget,
      );
      final back = find.text('Back to sign in');
      await tester.ensureVisible(back);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(ResetPasswordPage), findsOneWidget);
      expect(backend.requests, isEmpty);
      await _submit(tester);
      expect(find.text('Request a new link'), findsOneWidget);
      expect(backend.requests, hasLength(1));
    },
  );

  testWidgets('opening a link leaves an unrelated signed-in account in place', (
    tester,
  ) async {
    final native = _NativeLinks();
    const stored = {
      'safra.access_token': 'other-access',
      'safra.refresh_token': 'other-refresh',
    };
    final backend = SessionBackend((_) => (500, null), stored: stored);
    final container = await _start(
      tester,
      backend,
      session: SessionState.agency,
      initialPath: forgotPasswordPath,
    );
    await tester.pumpAndSettle();
    await native.deliver(_link(_token));
    await tester.pumpAndSettle();
    expect(find.byType(ResetPasswordPage), findsOneWidget);
    expect(container.read(sessionGateProvider).userId, 'another-account');
    expect(await const FlutterSecureStorage().readAll(), stored);
    expect(backend.requests, isEmpty);
  });

  testWidgets(
    'untrusted native input preserves normal startup and login navigation',
    (tester) async {
      final native = _NativeLinks(
        'https://example.org/reset-password#token=$_token',
      );
      final backend = SessionBackend((_) => (500, null));
      final container = await _start(tester, backend);
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      await native.deliver(
        'https://$_host/reset-password#token=$_token&token=$_secondToken',
      );
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
      container.read(appRouterProvider).go('/login');
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(backend.requests, isEmpty);
    },
  );
}
