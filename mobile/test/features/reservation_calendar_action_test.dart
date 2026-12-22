import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/data/repositories/reservations_repository.dart';
import 'package:mobile/features/reservations/reservation_calendar_action.dart';
import 'package:mobile/features/reservations/reservation_details_page.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/providers/offline_cache_providers.dart';
import 'package:mobile/providers/reservation_detail_providers.dart';
import 'package:mobile/providers/trip_providers.dart';

import '../support/offline_test_overrides.dart';

const _booking = 'private-booking-id';
const _trip = 'fcf2b4de-4675-4dea-aaf8-506029c8bd13';
const _add = 'Add to Google Calendar';

void main() {
  for (final status in [
    'pending_review',
    'waitlisted',
    'rejected',
    'cancelled_by_traveler',
    'cancelled_by_agency',
    'cancellation_requested',
    'unknown',
  ]) {
    testWidgets('hides the action for $status', (tester) async {
      final harness = _CalendarHarness(status: status);
      await harness.mount(tester);
      await _revealEnd(tester);
      expect(find.text(_add), findsNothing);
      expect(harness.requests, isEmpty);
    });
  }

  for (final (role, ticket) in [
    (null, false),
    ('agency', false),
    ('traveler', true),
  ]) {
    testWidgets('hides the action for role $role and ticket mode $ticket', (
      tester,
    ) async {
      final harness = _CalendarHarness(role: role, fromTicket: ticket);
      await harness.mount(tester);
      await _revealEnd(tester);
      expect(find.text(_add), findsNothing);
      expect(harness.requests, isEmpty);
    });
  }

  testWidgets('confirmed traveler opens a privately verified public event', (
    tester,
  ) async {
    final harness = _CalendarHarness();
    harness.live = () async => _payload(title: 'Djanet & le Tassili — رحلة');
    await harness.mount(tester);
    await _revealEnd(tester);
    expect(find.text('Trip announcements'), findsOneWidget);
    expect(find.text('Request cancellation'), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_2), findsOneWidget);
    await _tap(tester, _add);

    expect(harness.requests.map((request) => request.path), [
      '/reservations/$_booking',
    ]);
    final event = harness.launches.single;
    expect(event.queryParameters['text'], 'Djanet & le Tassili — رحلة');
    expect(event.queryParameters['dates'], '20270204T073000Z/20270206T170000Z');
    expect(event.queryParameters['location'], 'Alger · Gare d’Alger');
    expect(event.queryParameters['details'], contains('/trips/$_trip'));
    for (final private in [
      _booking,
      'PRIVATE-REFERENCE',
      'Private Traveler',
      'private@example.com',
      '213555012345',
      'private-answer',
    ]) {
      expect(Uri.decodeFull(event.toString()), isNot(contains(private)));
    }
  });

  for (final connection in [
    SafraConnection.offline,
    SafraConnection.backendUnavailable,
    SafraConnection.checking,
  ]) {
    testWidgets('disables the confirmed action while $connection', (
      tester,
    ) async {
      final harness = _CalendarHarness(connection: connection);
      await harness.mount(tester);
      await _revealEnd(tester);
      final finder = find.widgetWithText(OutlinedButton, _add);
      expect(tester.widget<OutlinedButton>(finder).onPressed, isNull);
      expect(find.textContaining('Connect to Safra to verify'), findsOneWidget);
      expect(harness.requests, isEmpty);
      expect(harness.launches, isEmpty);

      harness.network.state = SafraConnection.online;
      await tester.pumpAndSettle();
      await _tap(tester, _add);
      expect(harness.launches, hasLength(1));
    });
  }

  testWidgets(
    'never launches after the server reports a non-confirmed reservation',
    (tester) async {
      final harness = _CalendarHarness();
      harness.live = () async => _payload(status: 'cancellation_requested');
      await harness.mount(tester);
      await _revealEnd(tester);
      await _tap(tester, _add);
      expect(harness.launches, isEmpty);
      expect(find.text(_add), findsNothing);
      expect(
        find.text(
          'Only confirmed reservations can be added to Google Calendar.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('handles a failed live read and incomplete event dates', (
    tester,
  ) async {
    final harness = _CalendarHarness();
    harness.live = () async => throw StateError('network failure');
    await harness.mount(tester);
    await _revealEnd(tester);
    await _tap(tester, _add);
    expect(
      find.text('Safra couldn’t verify this reservation. Try again.'),
      findsOneWidget,
    );
    expect(harness.launches, isEmpty);

    harness.live = () async => _payload(end: '2027-02-03T00:00:00Z');
    await _tap(tester, _add);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(
      find.text(
        'This trip needs a valid departure and return time for Google Calendar.',
      ),
      findsOneWidget,
    );
    expect(harness.launches, isEmpty);
  });

  testWidgets('coalesces rapid taps during verification and launch', (
    tester,
  ) async {
    final verification = Completer<Map<String, dynamic>>();
    final launch = Completer<bool>();
    final harness = _CalendarHarness();
    harness.live = () => verification.future;
    harness.launch = (_) => launch.future;
    await harness.mount(tester);
    await _revealEnd(tester);
    final button = find.widgetWithText(OutlinedButton, _add);
    final press = tester.widget<OutlinedButton>(button).onPressed!;
    press();
    press();
    await tester.pump(const Duration(milliseconds: 16));
    expect(harness.requests, hasLength(1));
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    verification.complete(_payload());
    await tester.pump(const Duration(milliseconds: 16));
    expect(harness.launches, hasLength(1));
    press();
    await tester.pump();
    expect(harness.requests, hasLength(1));
    launch.complete(true);
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
  });

  testWidgets('an account switch during the live read prevents launch', (
    tester,
  ) async {
    final verification = Completer<Map<String, dynamic>>();
    final harness = _CalendarHarness();
    harness.live = () => verification.future;
    await harness.mount(tester);
    await _revealEnd(tester);
    await tester.tap(find.text(_add));
    await tester.pump(const Duration(milliseconds: 16));
    expect(harness.requests, hasLength(1));
    harness.account.state = const OfflineAccount('second-traveler', 'traveler');
    verification.complete(_payload());
    await tester.pumpAndSettle();
    expect(harness.launches, isEmpty);
  });

  for (final (locale, label, error, direction) in [
    (
      'en',
      'Add to Google Calendar',
      'Google Calendar couldn’t be opened. Check that a browser is available and try again.',
      TextDirection.ltr,
    ),
    (
      'fr',
      'Ajouter à Google Agenda',
      'Impossible d’ouvrir Google Agenda. Vérifiez qu’un navigateur est disponible, puis réessayez.',
      TextDirection.ltr,
    ),
    (
      'ar',
      'الإضافة إلى تقويم Google',
      'تعذّر فتح تقويم Google. تأكّد من توفر متصفّح ثم حاول مجددًا.',
      TextDirection.rtl,
    ),
  ]) {
    testWidgets(
      'localizes the action and launcher failure at enlarged text in $locale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final harness = _CalendarHarness();
        harness.launch = (_) async {
          if (locale == 'ar') throw StateError('no browser');
          return false;
        };
        await harness.mount(tester, locale: locale);
        await _revealEnd(tester);
        expect(Directionality.of(tester.element(find.text(label))), direction);
        await _tap(tester, label);
        expect(find.text(error), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<void> _revealEnd(WidgetTester tester) async {
  final list = find.byType(Scrollable).first;
  final position = tester.state<ScrollableState>(list).position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Map<String, dynamic> _payload({
  String status = 'confirmed',
  String title = 'Djanet and the Tassili',
  String end = '2027-02-06T17:00:00Z',
}) => {
  'id': _booking,
  'reference_code': 'PRIVATE-REFERENCE',
  'status': status,
  'seat_count': 1,
  'submitted_at': '2026-12-20T08:00:00Z',
  'next_action': 'Prepare for departure.',
  'trip': {
    'id': _trip,
    'title': title,
    'departure_city': 'Alger',
    'departure_location': 'Gare d’Alger',
    'destination_city': 'Djanet',
    'starts_at': '2027-02-04T08:30:00+01:00',
    'ends_at': end,
  },
  'participants': [
    {
      'full_name': 'Private Traveler',
      'email': 'private@example.com',
      'phone_e164': '+213555012345',
      'is_primary': true,
    },
  ],
  'answers': [
    {'field_label': 'Private answer', 'value': 'private-answer'},
  ],
};

class _CalendarHarness {
  _CalendarHarness({
    this.status = 'confirmed',
    this.fromTicket = false,
    this.role = 'traveler',
    this.connection = SafraConnection.online,
  });

  final String status;
  final bool fromTicket;
  final String? role;
  final SafraConnection connection;
  final requests = <RequestOptions>[];
  final launches = <Uri>[];
  Future<Map<String, dynamic>> Function() live = () async => _payload();
  Future<bool> Function(Uri) launch = (_) async => true;
  late final StateController<SafraConnection> network;
  late final StateController<OfflineAccount?> account;

  Future<void> mount(WidgetTester tester, {String locale = 'en'}) async {
    final networkState = StateProvider((_) => connection);
    final accountState = StateProvider<OfflineAccount?>(
      (_) => role == null ? null : OfflineAccount('traveler', role!),
    );
    final dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8062/api/v1'))
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) async {
            requests.add(request);
            try {
              handler.resolve(
                Response(
                  requestOptions: request,
                  data: await live(),
                  statusCode: 200,
                ),
              );
            } catch (error) {
              handler.reject(
                DioException(requestOptions: request, error: error),
              );
            }
          },
        ),
      );
    final container = ProviderContainer(
      overrides: [
        ...offlineTestOverrides(),
        connectionStatusProvider.overrideWith((ref) => ref.watch(networkState)),
        offlineAccountProvider.overrideWith((ref) => ref.watch(accountState)),
        reservationsRepositoryProvider.overrideWithValue(
          ReservationsRepository(dio),
        ),
        reservationDetailsProvider(_booking).overrideWith(
          (_) async => ReservationDetails.fromJson(_payload(status: status)),
        ),
        tripDetailsProvider(_trip).overrideWith((_) async => null),
        googleCalendarLauncherProvider.overrideWithValue((url) {
          launches.add(url);
          return launch(url);
        }),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(dio.close);
    network = container.read(networkState.notifier);
    account = container.read(accountState.notifier);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReservationDetailsPage(
            reservationId: _booking,
            fromTicket: fromTicket,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
