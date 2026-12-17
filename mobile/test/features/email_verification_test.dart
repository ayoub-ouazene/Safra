import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/locale_controller.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/core/network/api_config.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/security/token_storage.dart';
import 'package:mobile/data/models/email_registration_models.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/auth/pending_registration_controller.dart';

import '../support/offline_test_overrides.dart';
import '../support/registration_responses.dart';
import '../support/session_backend.dart';

const _url = '/auth/registrations/registration';
const _tokenKey = 'safra.pending_registration';
const _email = 'traveler@example.com';

Map<String, Object> _error(
  String code, [
  Map<String, Object> details = const {},
]) => {
  'error': {
    'code': code,
    'details': details,
    'message': 'Internal provider details',
  },
};

String _saved(DateTime now) => jsonEncode({
  'api': ApiConfig.baseUrl,
  'id': 'registration',
  'credential': 'fixture-continuation',
  'role': 'traveler',
  'email_hint': 't•••@example.com',
  'expires_at': now.add(const Duration(minutes: 20)).toIso8601String(),
});

ProviderContainer _container(
  SessionBackend backend, {
  DateTime Function()? clock,
  bool widgets = false,
  ConnectivityService? offlineConnection,
}) {
  final connection =
      offlineConnection ??
      ConnectivityService(initialStatus: SafraConnection.online);
  addTearDown(connection.dispose);
  final container = ProviderContainer(
    overrides: [
      apiClientProvider.overrideWithValue(backend.client),
      if (widgets)
        ...offlineTestOverrides()
      else
        connectivityServiceProvider.overrideWithValue(connection),
      if (clock != null) registrationClockProvider.overrideWithValue(clock),
    ],
  );
  addTearDown(() {
    container.dispose();
    backend.client.close();
  });
  return container;
}

Future<bool> _start(ProviderContainer container, {Object? owner}) {
  return container
      .read(pendingRegistrationProvider.notifier)
      .start(
        owner: owner ?? Object(),
        role: RegistrationRole.traveler,
        email: _email,
        submit: () => container
            .read(authRepositoryProvider)
            .registerTraveler(
              email: _email,
              password: 'test-password-only',
              firstName: 'Test',
              lastName: 'Traveler',
              phone: '0555123456',
              dateOfBirth: '1998-03-12',
              wilaya: '16',
              locale: 'fr',
            ),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'continuation bypasses ordinary auth on every request and on a 401',
    () async {
      final backend = SessionBackend(
        (request) {
          expect(
            request.headers['Authorization'],
            'Bearer fixture-continuation',
          );
          return switch (request.path) {
            _url =>
              request.method == 'DELETE'
                  ? (204, null)
                  : (200, registrationResponse()),
            '$_url/resend' => (202, registrationResponse(challenge: 'next')),
            '$_url/verify' => (401, _error('REGISTRATION_NOT_FOUND')),
            _ => throw StateError('Unexpected refresh'),
          };
        },
        stored: {
          'safra.access_token': 'account',
          'safra.refresh_token': 'ordinary',
        },
      );
      addTearDown(backend.client.close);
      final auth = AuthRepository(backend.client);
      await auth.registrationStatus('registration', 'fixture-continuation');
      await auth.resendRegistration(
        'registration',
        'fixture-continuation',
        null,
      );
      expect(backend.requests.last.data, isEmpty);
      await expectLater(
        auth.verifyRegistration(
          'registration',
          'fixture-continuation',
          'first',
          '012345',
        ),
        throwsA(isA<ApiException>()),
      );
      await auth.cancelRegistration('registration', 'fixture-continuation');
      expect(await const TokenStorage().readAccessToken(), 'account');
      expect(await const TokenStorage().readRefreshToken(), 'ordinary');
      expect(backend.requests, hasLength(4));
    },
  );

  test('start rejects duplicate submissions and local storage holds only continuation data', () async {
    final response = Completer<TestReply>();
    final backend = SessionBackend((request) => response.future);
    final container = _container(backend);
    final owner = Object();
    final first = _start(container, owner: owner);
    expect(
      container.read(pendingRegistrationProvider).phase,
      RegistrationPhase.starting,
    );
    expect(await _start(container, owner: owner), false);
    response.complete((202, registrationResponse(started: true)));
    expect(await first, true);
    expect(backend.requests.single.queryParameters['locale'], 'fr');
    expect(await const TokenStorage().readAccessToken(), isNull);
    final saved = await const TokenStorage().readPendingRegistration();
    expect(saved, contains('fixture-continuation'));
    expect(saved, isNot(contains(_email)));
    expect(saved, isNot(contains('test-password-only')));
    expect(saved, isNot(contains('challenge')));
  });

  test('duplicate account and rate limiting are mapped without exposing raw messages', () async {
    var count = 0;
    final backend = SessionBackend(
      (_) => ++count == 1
          ? (409, _error('ACCOUNT_ALREADY_EXISTS'))
          : (
              429,
              _error('REGISTRATION_RATE_LIMITED', {'retry_after_seconds': 23}),
            ),
    );
    final container = _container(backend);
    expect(await _start(container), false);
    expect(
      container.read(pendingRegistrationProvider).issue,
      RegistrationIssue.duplicate,
    );
    expect(await _start(container), false);
    final state = container.read(pendingRegistrationProvider);
    expect(state.issue, RegistrationIssue.rateLimited);
    expect(state.retryAt, isNotNull);
    expect(await const TokenStorage().readPendingRegistration(), isNull);
  });

  test('resend uses timestamps, recovers a lost response and verifies only the replacement', () async {
    var now = DateTime.now();
    var resumed = false;
    final backend = SessionBackend((request) {
      return switch (request.path) {
        '/auth/register/traveler' => (
          202,
          registrationResponse(started: true, now: now),
        ),
        _url => (
          200,
          registrationResponse(
            now: now,
            resend: !resumed,
            challenge: resumed ? 'replacement' : 'first',
          ),
        ),
        '$_url/resend' => (() {
          expect(request.data, {'challenge_id': 'first'});
          resumed = true;
          return (503, _error('REGISTRATION_UNAVAILABLE'));
        })(),
        '$_url/verify' => (() {
          expect(request.data, {
            'challenge_id': 'replacement',
            'code': '012345',
          });
          return (201, registrationAuth('traveler'));
        })(),
        _ => (404, null),
      };
    });
    final container = _container(backend, clock: () => now);
    final controller = container.read(pendingRegistrationProvider.notifier);
    await _start(container);
    expect(controller.canResend, false);
    await controller.resend();
    expect(backend.requests, hasLength(1));
    now = now.add(const Duration(seconds: 61));
    await controller.refresh();
    expect(controller.canResend, true);
    await controller.resend();
    expect(
      container.read(pendingRegistrationProvider).status?.challenge?.id,
      'replacement',
    );
    await controller.verify('012345');
    expect(await const TokenStorage().readAccessToken(), 'issued');
    await Future<void>.delayed(Duration.zero);
    expect(await const TokenStorage().readPendingRegistration(), isNull);
  });

  test(
    'expiry clears the persisted continuation and blocks verification',
    () async {
      var now = DateTime.now();
      final backend = SessionBackend(
        (_) => (202, registrationResponse(started: true, now: now)),
      );
      final container = _container(backend, clock: () => now);
      final controller = container.read(pendingRegistrationProvider.notifier);
      await _start(container);
      now = now.add(const Duration(minutes: 10));
      controller.tick();
      expect(
        container.read(pendingRegistrationProvider).phase,
        RegistrationPhase.expired,
      );
      await controller.verify('012345');
      expect(backend.requests, hasLength(1));
      await Future<void>.delayed(Duration.zero);
      expect(await const TokenStorage().readPendingRegistration(), isNull);
    },
  );

  test('an invalid code leaves the participant signed out and the challenge reusable', () async {
    final backend = SessionBackend(
      (request) => switch (request.path) {
        '/auth/register/traveler' => (202, registrationResponse(started: true)),
        '$_url/verify' => (400, _error('REGISTRATION_CODE_INVALID')),
        _url => (200, registrationResponse()),
        _ => (404, null),
      },
    );
    final container = _container(backend);
    final controller = container.read(pendingRegistrationProvider.notifier);
    await _start(container);
    await controller.verify('012345');
    expect(
      container.read(pendingRegistrationProvider).issue,
      RegistrationIssue.invalidCode,
    );
    expect(controller.canVerify, isTrue);
    expect(await const TokenStorage().readAccessToken(), isNull);
  });

  test(
    'a saved continuation with a missing challenge recovers the first dispatch',
    () async {
      final backend = SessionBackend(
        (request) => switch (request.path) {
          _url => (200, registrationResponse(challenge: null, resend: true)),
          '$_url/resend' => (202, registrationResponse()),
          _ => (404, null),
        },
        stored: {_tokenKey: _saved(DateTime.now())},
      );
      final container = _container(backend);
      final controller = container.read(pendingRegistrationProvider.notifier);
      await controller.restore();
      expect(
        container.read(pendingRegistrationProvider).status?.challenge,
        isNull,
      );
      expect(controller.canResend, isTrue);
      await controller.resend();
      expect(backend.requests.last.data, isEmpty);
      expect(
        container.read(pendingRegistrationProvider).status?.challenge?.id,
        'first',
      );
    },
  );

  test('a late start from an abandoned attempt cannot overwrite a new continuation', () async {
    final delayed = Completer<TestReply>();
    var starts = 0;
    final backend = SessionBackend((request) {
      if (request.method == 'DELETE') return (204, null);
      return ++starts == 1
          ? delayed.future
          : (202, registrationResponse(registrationId: 'next', started: true));
    });
    final container = _container(backend);
    final controller = container.read(pendingRegistrationProvider.notifier);
    final first = _start(container);
    controller.abandon();
    expect(await _start(container), true);
    delayed.complete((202, registrationResponse(started: true)));
    expect(await first, false);
    expect(container.read(pendingRegistrationProvider).status?.id, 'next');
    expect(
      (await const TokenStorage().readPendingRegistration()),
      contains('"id":"next"'),
    );
  });

  test('cancellation during the secure write rolls back tokens without a session event', () async {
    final storage = _BlockedTokenStorage();
    final api = ApiClient(tokenStorage: storage);
    addTearDown(api.close);
    final sessions = <bool>[];
    final listener = api.sessionChanges.listen(sessions.add);
    addTearDown(listener.cancel);
    var current = true;
    final result = api.saveRegistrationSession(
      accessToken: 'stale',
      refreshToken: 'stale-refresh',
      expectedGeneration: api.sessionGeneration,
      isCurrent: () => current,
      onCommitted: () => fail('The cancelled write must not commit'),
    );
    await storage.entered.future;
    current = false;
    storage.release.complete();
    expect(await result, false);
    expect(await api.hasStoredSession(), false);
    expect(sessions, isEmpty);
  });

  test(
    'offline restore preserves the continuation until status can be checked',
    () async {
      final backend = SessionBackend(
        (_) => (200, registrationResponse()),
        stored: {_tokenKey: _saved(DateTime.now())},
      );
      final connection = ConnectivityService(
        initialStatus: SafraConnection.offline,
        checkInterfaces: () async => [ConnectivityResult.wifi],
        checkBackend: () async => true,
      );
      final container = _container(backend, offlineConnection: connection);
      final controller = container.read(pendingRegistrationProvider.notifier);
      await controller.restore();
      expect(
        container.read(pendingRegistrationProvider).issue,
        RegistrationIssue.offline,
      );
      expect(await const TokenStorage().readPendingRegistration(), isNotNull);
      await controller.verify('012345');
      await controller.resend();
      expect(backend.requests, isEmpty);
      await connection.check();
      await controller.refresh();
      expect(backend.requests.single.path, _url);
      expect(controller.canVerify, true);
    },
  );

  testWidgets('restore and recover a completed registration through sign-in', (
    tester,
  ) async {
    final backend = SessionBackend(
      (request) =>
          (200, registrationResponse(state: 'completed', challenge: null)),
      stored: {_tokenKey: _saved(DateTime.now())},
    );
    final container = _container(backend, widgets: true);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SafraApp()),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Your account is ready. Sign in to continue.'),
      findsOneWidget,
    );
    expect(container.read(sessionGateProvider).state, SessionState.guest);
    expect(
      backend.requests.single.headers['Authorization'],
      'Bearer fixture-continuation',
    );
    expect(await const TokenStorage().readPendingRegistration(), isNull);
  });

  testWidgets(
    'leaving while verification is in flight rejects duplicate taps and late tokens',
    (tester) async {
      final reply = Completer<TestReply>();
      final backend = SessionBackend((request) {
        if (request.path == '$_url/verify') return reply.future;
        if (request.method == 'DELETE' || request.path == '/auth/logout') {
          return (204, null);
        }
        return (200, registrationResponse());
      }, stored: {_tokenKey: _saved(DateTime.now())});
      final container = _container(backend, widgets: true);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SafraApp(),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('registration-otp'));
      await tester.enterText(field, '012345');
      await tester.pump();
      final verify = find.widgetWithText(ElevatedButton, 'Verify email');
      await tester.ensureVisible(verify);
      await tester.pump();
      await tester.tap(verify);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        container.read(pendingRegistrationProvider).phase,
        RegistrationPhase.verifying,
      );
      expect(tester.widget<ElevatedButton>(verify).onPressed, isNull);
      await container
          .read(pendingRegistrationProvider.notifier)
          .verify('012345');
      expect(
        backend.requests.where((request) => request.path == '$_url/verify'),
        hasLength(1),
      );
      container.read(appRouterProvider).go('/login');
      await tester.pumpAndSettle();
      reply.complete((201, registrationAuth('traveler')));
      await tester.pumpAndSettle();
      expect(container.read(sessionGateProvider).state, SessionState.guest);
      expect(await const TokenStorage().readAccessToken(), isNull);
      expect(await const TokenStorage().readPendingRegistration(), isNull);
      expect(
        backend.requests.where((request) => request.path == '/auth/logout'),
        hasLength(1),
      );
    },
  );

  for (final (locale, title, direction) in [
    ('en', 'Verify your email', TextDirection.ltr),
    ('fr', 'Vérifiez votre adresse e-mail', TextDirection.ltr),
    ('ar', 'تحقّق من بريدك الإلكتروني', TextDirection.rtl),
  ]) {
    testWidgets(
      'localized verification screen in $locale fits compact and keyboard layouts',
      (tester) async {
        const imageDirectory = String.fromEnvironment('SAFRA_OTP_VISUAL_DIR');
        if (imageDirectory.isNotEmpty) {
          await tester.runAsync(() => _loadScreenshotFonts(locale));
        }
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 760);
        addTearDown(tester.view.reset);
        final now = DateTime.now();
        final backend = SessionBackend(
          (_) => (200, registrationResponse(now: now)),
          stored: {_tokenKey: _saved(now)},
        );
        final container = _container(backend, widgets: true, clock: () => now);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RepaintBoundary(key: boundary, child: const SafraApp()),
          ),
        );
        await tester.pumpAndSettle();
        await container
            .read(localeControllerProvider.notifier)
            .setLanguage(locale);
        await tester.pumpAndSettle();
        expect(find.text(title), findsOneWidget);
        final field = find.byKey(const ValueKey('registration-otp'));
        expect(Directionality.of(tester.element(field)), direction);
        expect(tester.widget<TextFormField>(field).controller, isNotNull);
        expect(
          tester
              .widget<TextField>(
                find.descendant(of: field, matching: find.byType(TextField)),
              )
              .textDirection,
          TextDirection.ltr,
        );
        expect(
          tester.widget<Text>(find.text('t•••@example.com')).textDirection,
          TextDirection.ltr,
        );
        if (imageDirectory.isNotEmpty) {
          await tester.ensureVisible(field);
          await tester.enterText(field, '012345');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 350)),
          );
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            final render =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final picture = await render.toImage(pixelRatio: 2);
            try {
              final bytes = (await picture.toByteData(
                format: ui.ImageByteFormat.png,
              ))!;
              await File('$imageDirectory/verify-email-$locale.png')
                  .writeAsBytes(bytes.buffer.asUint8List());
            } finally {
              picture.dispose();
            }
          });
        }
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        await tester.ensureVisible(field);
        await tester.enterText(field, '٠١٢٣٤٥٦');
        await tester.pumpAndSettle();
        expect(tester.widget<TextFormField>(field).controller!.text, '012345');
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<void> _loadScreenshotFonts(String locale) async {
  final text = FontLoader('Inter');
  if (locale == 'ar') {
    final windows = Platform.environment['SystemRoot'] ?? r'C:\Windows';
    for (final font in ['arial.ttf', 'arialbd.ttf']) {
      text.addFont(
        File('$windows/Fonts/$font').readAsBytes().then(ByteData.sublistView),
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

class _BlockedTokenStorage extends TokenStorage {
  final entered = Completer<void>();
  final release = Completer<void>();
  String? access;
  String? refresh;

  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => refresh;
  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    entered.complete();
    await release.future;
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}
