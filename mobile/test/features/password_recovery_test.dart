import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/locale_controller.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/auth/login_page.dart';
import 'package:mobile/features/auth/password_recovery_controller.dart';
import 'package:mobile/features/auth/password_recovery_navigation.dart';
import 'package:mobile/features/auth/password_recovery_pages.dart';
import 'package:mobile/l10n/l10n.dart';

import '../support/offline_test_overrides.dart';
import '../support/session_backend.dart';

const _request = '/auth/password-reset/request';
const _confirm = '/auth/password-reset/confirm';
const _emailAddress = 'traveler@example.com';
const _accepted = (202, {'message': 'A deliberately unused backend message.'});
const _invalidToken = (
  400,
  {
    'error': {
      'code': 'PASSWORD_RESET_TOKEN_INVALID',
      'message': 'Backend token message',
    },
  },
);
final _fakeToken = List.filled(43, 'A').join();

final _email = find.byKey(const ValueKey('recovery-email'));
final _password = find.byKey(const ValueKey('recovery-new-password'));
final _confirmation = find.byKey(const ValueKey('recovery-confirm-password'));

Future<ProviderContainer> _boot(
  WidgetTester tester,
  SessionBackend backend, {
  String locale = 'en',
  String start = '/login',
  SessionState session = SessionState.guest,
  DateTime Function()? clock,
  GlobalKey? capture,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 760);
  addTearDown(tester.view.reset);
  final gate =
      SessionGate(
        backend.client,
        AuthRepository(backend.client),
        checkOnStart: false,
      )..setStateForTest(
        session,
        session == SessionState.guest ? null : 'other-account',
      );
  final container = ProviderContainer(
    overrides: [
      apiClientProvider.overrideWithValue(backend.client),
      sessionGateProvider.overrideWithValue(gate),
      ...offlineTestOverrides(),
      if (clock != null) passwordRecoveryClockProvider.overrideWithValue(clock),
    ],
  );
  addTearDown(() {
    container.dispose();
    gate.dispose();
    backend.client.close();
  });
  await container.read(localeControllerProvider.notifier).setLanguage(locale);
  container.read(appRouterProvider).go(start);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(key: capture, child: const SafraApp()),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<PasswordResetEntry> _openReset(
  WidgetTester tester,
  ProviderContainer container,
) async {
  final entry = PasswordResetEntry.fromToken(_fakeToken)!;
  unawaited(entry.open(container.read(appRouterProvider)));
  await tester.pumpAndSettle();
  return entry;
}

Future<void> _enter(WidgetTester tester, Finder field, String value) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
}

EditableText _input(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );

Finder _submit(String label) => find.widgetWithText(ElevatedButton, label);

void main() {
  testWidgets(
    'forgot action prefills email, validates it, and returns to the same login',
    (tester) async {
      final backend = SessionBackend((_) => (500, null));
      await _boot(tester, backend);
      final loginEmail = find.byType(TextFormField).first;
      await _enter(tester, loginEmail, '  $_emailAddress  ');
      await _tap(tester, find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      expect(_input(tester, _email).controller.text, _emailAddress);
      await _enter(tester, _email, 'name..tag@example.com');
      await _tap(tester, _submit('Send reset link'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address'), findsOneWidget);
      expect(backend.requests, isEmpty);
      await _tap(tester, find.text('Back to sign in'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(_input(tester, loginEmail).controller.text, '  $_emailAddress  ');
    },
  );

  testWidgets(
    'slow request uses its own timeout, submits once, and starts the generic cooldown',
    (tester) async {
      var now = DateTime.utc(2026, 12, 18);
      final backend = SessionBackend((request) async {
        expect(request.path, _request);
        await Future<void>.delayed(const Duration(seconds: 13));
        return _accepted;
      });
      await _boot(
        tester,
        backend,
        locale: 'fr',
        start: forgotPasswordPath,
        clock: () => now,
      );
      final strings = tester.element(_email).l10n;
      await _enter(tester, _email, ' $_emailAddress ');
      await _tap(tester, _submit(strings.recoverySendLink));
      final pending = _submit(strings.recoverySending);
      expect(tester.widget<ElevatedButton>(pending).onPressed, isNull);
      await tester.tap(pending);
      await tester.pump(const Duration(seconds: 12));
      expect(find.text(strings.recoveryLinkRequested), findsNothing);
      final request = backend.requests.single;
      expect(request.data, {'email': _emailAddress, 'locale': 'fr'});
      expect(request.receiveTimeout, const Duration(seconds: 30));
      expect(request.followRedirects, isFalse);
      expect(request.headers['Authorization'], isNull);
      expect(request.uri.query, isEmpty);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text(strings.recoveryLinkRequested), findsOneWidget);
      expect(find.text('A deliberately unused backend message.'), findsNothing);
      expect(
        tester
            .widget<ElevatedButton>(_submit(strings.recoveryResendIn(60)))
            .onPressed,
        isNull,
      );
      now = now.add(const Duration(seconds: 60));
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester
            .widget<ElevatedButton>(_submit(strings.recoverySendLink))
            .onPressed,
        isNotNull,
      );
      expect(backend.requests, hasLength(1));
    },
  );

  testWidgets(
    'reset validates Unicode length and exact confirmation, then leaves a clean sign-in',
    (tester) async {
      final reply = Completer<TestReply>();
      final backend = SessionBackend((_) => reply.future);
      final container = await _boot(tester, backend);
      final entry = await _openReset(tester, container);
      final strings = tester.element(_password).l10n;
      final submit = _submit(strings.recoveryResetAction);
      expect(_input(tester, _password).obscureText, isTrue);
      expect(_input(tester, _confirmation).obscureText, isTrue);
      await _tap(tester, find.byTooltip(strings.uiShowPassword));
      expect(_input(tester, _password).obscureText, isFalse);
      expect(_input(tester, _confirmation).obscureText, isTrue);
      await _tap(tester, find.byTooltip(strings.recoveryShowConfirmation));
      expect(_input(tester, _confirmation).obscureText, isFalse);

      await _enter(tester, _password, '🧳🧳🧳🧳🧳');
      await _enter(tester, _confirmation, 'different');
      await _tap(tester, submit);
      expect(find.text(strings.uiUseAtLeast6Characters), findsOneWidget);
      expect(find.text(strings.uiPasswordsMustMatch), findsOneWidget);
      await _enter(tester, _password, List.filled(129, '🧳').join());
      await _tap(tester, submit);
      expect(find.text(strings.uiUseAtMost128Characters), findsOneWidget);
      expect(backend.requests, isEmpty);

      const valid = ' 🧳🧳🧳🧳 ';
      await _enter(tester, _password, valid);
      await _enter(tester, _confirmation, valid.trim());
      await _tap(tester, submit);
      expect(find.text(strings.uiPasswordsMustMatch), findsOneWidget);
      expect(backend.requests, isEmpty);
      await _enter(tester, _confirmation, valid);
      await _tap(tester, submit);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_submit(strings.recoveryResetting), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(_submit(strings.recoveryResetting))
            .onPressed,
        isNull,
      );
      final request = backend.requests.single;
      expect(request.path, _confirm);
      expect(request.data, {'token': _fakeToken, 'new_password': valid});
      final routerState = container
          .read(appRouterProvider)
          .routeInformationProvider
          .value;
      expect(routerState.uri.toString(), isNot(contains(_fakeToken)));
      expect(routerState.state.toString(), isNot(contains(_fakeToken)));
      expect(routerState.state.toString(), isNot(contains(valid)));
      expect(entry.takeToken(), isNull);
      reply.complete((204, null));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(strings.recoveryPasswordChanged), findsOneWidget);
      expect(find.byType(ResetPasswordPage), findsNothing);
      expect(backend.requests, hasLength(1));
      expect(await const FlutterSecureStorage().readAll(), isEmpty);
    },
  );

  for (final scenario in ['expired', 'reused']) {
    testWidgets(
      '$scenario link offers a new request and drops the credentials',
      (tester) async {
        var firstUse = scenario == 'reused';
        final backend = SessionBackend((_) {
          if (!firstUse) return _invalidToken;
          firstUse = false;
          return (204, null);
        });
        final container = await _boot(tester, backend);
        await _openReset(tester, container);
        final strings = tester.element(_password).l10n;
        if (scenario == 'reused') {
          await _enter(tester, _password, 'test password');
          await _enter(tester, _confirmation, 'test password');
          await _tap(tester, _submit(strings.recoveryResetAction));
          await tester.pumpAndSettle();
          expect(find.byType(LoginPage), findsOneWidget);
          await _openReset(tester, container);
        }
        await _enter(tester, _password, 'test password');
        await _enter(tester, _confirmation, 'test password');
        await _tap(tester, _submit(strings.recoveryResetAction));
        await tester.pumpAndSettle();
        expect(find.text(strings.recoveryInvalidLink), findsOneWidget);
        expect(_password, findsNothing);
        expect(_confirmation, findsNothing);
        await _tap(tester, _submit(strings.recoveryRequestNewLink));
        await tester.pumpAndSettle();
        expect(find.byType(ForgotPasswordPage), findsOneWidget);
        expect(backend.requests, hasLength(scenario == 'reused' ? 2 : 1));
      },
    );
  }

  testWidgets('a raw URL cannot open a reset form or submit a token', (
    tester,
  ) async {
    final backend = SessionBackend((_) => (500, null));
    final container = await _boot(
      tester,
      backend,
      start: '/reset-password#token=$_fakeToken',
    );
    expect(find.byType(ForgotPasswordPage), findsOneWidget);
    expect(find.byType(ResetPasswordPage), findsNothing);
    expect(
      container
          .read(appRouterProvider)
          .routeInformationProvider
          .value
          .uri
          .fragment,
      isEmpty,
    );
    expect(backend.requests, isEmpty);
  });

  testWidgets(
    'network and 503 errors allow a manual retry with the preserved email',
    (tester) async {
      var attempts = 0;
      final backend = SessionBackend((request) {
        if (++attempts == 1) {
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.connectionError,
          );
        }
        return (
          503,
          {
            'error': {'message': 'Untranslated provider payload'},
          },
        );
      });
      await _boot(tester, backend, start: forgotPasswordPath);
      final strings = tester.element(_email).l10n;
      await _enter(tester, _email, _emailAddress);
      await _tap(tester, _submit(strings.recoverySendLink));
      await tester.pumpAndSettle();
      expect(find.text(strings.recoveryNetworkError), findsOneWidget);
      expect(backend.requests, hasLength(1));
      await _tap(tester, _submit(strings.recoverySendLink));
      await tester.pumpAndSettle();
      expect(find.text(strings.recoveryUnavailable), findsOneWidget);
      expect(find.text('Untranslated provider payload'), findsNothing);
      expect(_input(tester, _email).controller.text, _emailAddress);
      expect(backend.requests, hasLength(2));
    },
  );

  testWidgets(
    'structured 422 is attached to the new password without displaying backend text',
    (tester) async {
      final backend = SessionBackend(
        (_) => (
          422,
          {
            'error': {
              'code': 'REQUEST_VALIDATION_FAILED',
              'details': [
                {
                  'location': ['body', 'new_password'],
                  'type': 'string_too_long',
                  'message': 'Backend field text',
                },
              ],
            },
          },
        ),
      );
      final container = await _boot(tester, backend);
      await _openReset(tester, container);
      final strings = tester.element(_password).l10n;
      await _enter(tester, _password, 'test password');
      await _enter(tester, _confirmation, 'test password');
      await _tap(tester, _submit(strings.recoveryResetAction));
      await tester.pumpAndSettle();
      expect(find.text(strings.uiUseAtMost128Characters), findsOneWidget);
      expect(find.text('Backend field text'), findsNothing);
      await _enter(tester, _password, 'new attempt');
      expect(find.text(strings.uiUseAtMost128Characters), findsNothing);
    },
  );

  testWidgets(
    'leaving a pending reset cancels it and ignores a stale completion',
    (tester) async {
      final reply = Completer<TestReply>();
      final backend = SessionBackend((_) => reply.future);
      final container = await _boot(tester, backend);
      await _openReset(tester, container);
      final strings = tester.element(_password).l10n;
      await _enter(tester, _password, 'test password');
      await _enter(tester, _confirmation, 'test password');
      await _tap(tester, _submit(strings.recoveryResetAction));
      await tester.pump(const Duration(milliseconds: 100));
      final pending = backend.requests.single;
      await _tap(tester, find.text(strings.recoveryBackToSignIn));
      expect(pending.cancelToken!.isCancelled, isTrue);
      reply.complete((204, null));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text(strings.recoveryPasswordChanged), findsNothing);
      await _openReset(tester, container);
      expect(_input(tester, _password).controller.text, isEmpty);
      expect(_input(tester, _confirmation).controller.text, isEmpty);
    },
  );

  testWidgets(
    'an unrelated session survives opening recovery and receiving a 401',
    (tester) async {
      const stored = {
        'safra.access_token': 'another-access',
        'safra.refresh_token': 'another-refresh',
      };
      final backend = SessionBackend((request) {
        expect(request.path, _request);
        expect(request.headers['Authorization'], isNull);
        return (
          401,
          {
            'error': {'code': 'AUTH_REQUIRED'},
          },
        );
      }, stored: stored);
      final container = await _boot(
        tester,
        backend,
        session: SessionState.traveler,
        start: forgotPasswordPath,
      );
      await _enter(tester, _email, _emailAddress);
      await _tap(tester, _submit('Send reset link'));
      await tester.pumpAndSettle();
      expect(backend.requests.map((request) => request.path), [_request]);
      expect(await const FlutterSecureStorage().readAll(), stored);
      expect(container.read(sessionGateProvider).state, SessionState.traveler);
      expect(container.read(sessionGateProvider).userId, 'other-account');
    },
  );

  for (final locale in ['en', 'fr', 'ar']) {
    testWidgets('recovery copy and compact layout work in $locale', (
      tester,
    ) async {
      const captureDir = String.fromEnvironment('SAFRA_RECOVERY_VISUAL_DIR');
      final boundary = captureDir.isEmpty ? null : GlobalKey();
      if (boundary != null) await tester.runAsync(() => _loadFonts(locale));
      final backend = SessionBackend((_) => _accepted);
      final container = await _boot(
        tester,
        backend,
        locale: locale,
        start: forgotPasswordPath,
        capture: boundary,
      );
      final context = tester.element(_email);
      final strings = context.l10n;
      expect(
        Directionality.of(context),
        locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(
        tester
            .widget<TextField>(
              find.descendant(of: _email, matching: find.byType(TextField)),
            )
            .textDirection,
        TextDirection.ltr,
      );
      expect(find.text(strings.recoveryForgotTitle), findsOneWidget);
      if (boundary != null && locale == 'en') {
        await _capture(tester, boundary, '$captureDir/forgot-en.png');
      }

      await _enter(tester, _email, _emailAddress);
      await _tap(tester, _submit(strings.recoverySendLink));
      await tester.pumpAndSettle();
      expect(find.text(strings.recoveryLinkRequested), findsOneWidget);
      if (boundary != null && locale == 'fr') {
        await _capture(tester, boundary, '$captureDir/confirmation-fr.png');
      }

      await _openReset(tester, container);
      expect(find.text(strings.recoveryResetTitle), findsOneWidget);
      expect(find.text(strings.recoveryConfirmPassword), findsOneWidget);
      if (boundary != null && locale == 'ar') {
        await _capture(tester, boundary, '$captureDir/reset-ar.png');
      }
      tester.view.physicalSize = const Size(320, 600);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pumpAndSettle();
      await tester.ensureVisible(_submit(strings.recoveryResetAction));
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _loadFonts(String locale) async {
  final text = FontLoader('Inter');
  if (locale == 'ar' && Platform.isWindows) {
    final windows = Platform.environment['SystemRoot'] ?? r'C:\Windows';
    for (final name in ['arial.ttf', 'arialbd.ttf']) {
      text.addFont(
        File('$windows/Fonts/$name').readAsBytes().then(ByteData.sublistView),
      );
    }
  } else {
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      text.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await Future.wait([text.load(), icons.load()]);
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundary,
  String path,
) async {
  // Widget-test asset decoding is asynchronous, including the SVG logo.
  for (
    var attempt = 0;
    attempt < 5 && find.byIcon(Icons.travel_explore).evaluate().isNotEmpty;
    attempt++
  ) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }
  await tester.runAsync(() async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 2);
    try {
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      final output = File(path);
      await output.parent.create(recursive: true);
      await output.writeAsBytes(png.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}
