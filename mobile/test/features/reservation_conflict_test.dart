import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app_router.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/data/models/profile_models.dart';
import 'package:mobile/data/models/registration_models.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/data/repositories/reservations_repository.dart';
import 'package:mobile/features/booking_form/registration_form_page.dart';
import 'package:mobile/features/companions/participant_draft.dart';
import 'package:mobile/features/companions/participants_page.dart';
import 'package:mobile/features/reservations/request_submitted_page.dart';
import 'package:mobile/features/reservations/reservation_details_page.dart';
import 'package:mobile/features/reservations/review_reservation_page.dart';
import 'package:mobile/features/trip_details/trip_details_page.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/providers/form_providers.dart';
import 'package:mobile/providers/notification_providers.dart';
import 'package:mobile/providers/profile_providers.dart';
import 'package:mobile/providers/reservation_detail_providers.dart';
import 'package:mobile/providers/reservation_providers.dart';
import 'package:mobile/providers/trip_providers.dart';

import '../support/offline_test_overrides.dart';
import '../support/session_backend.dart';

const _tripId = 'trip-id';
const _reservationId = 'reservation-id';
const _captureDirectory = String.fromEnvironment('SAFRA4_CAPTURE_DIR');
const _tripData = <String, dynamic>{
  'id': _tripId,
  'title': 'Djanet and the Tassili',
  'description': 'A small-group Saharan expedition.',
  'category_code': 'sahara',
  'departure_wilaya_code': '16',
  'departure_city': 'Algiers',
  'departure_location': 'Airport',
  'destination_wilaya_code': '56',
  'destination_city': 'Djanet',
  'destination_location': 'Camp',
  'starts_at': '2027-02-06T08:00:00Z',
  'ends_at': '2027-02-08T08:00:00Z',
  'duration_days': 3,
  'price_per_person_dzd': '24000',
  'capacity': 8,
  'allow_companions': true,
  'max_participants_per_reservation': 3,
  'status': 'published',
  'available_seats': 8,
};
final _trip = Trip.fromJson(_tripData);

const _activeConflict = ReservationSubmissionConflict(
  ReservationConflictKind.active,
  reservationId: _reservationId,
  status: 'pending_review',
);

class _Submission {
  _Submission(this.key, this.participants, this.booking, this.answers);
  final String? key;
  final List<Map<String, dynamic>> participants;
  final List<Map<String, dynamic>> booking;
  final List<Map<String, dynamic>> answers;
  final result = Completer<ReservationDetails>();

  void timeout() => result.completeError(
    DioException(
      requestOptions: RequestOptions(),
      type: DioExceptionType.receiveTimeout,
    ),
  );
}

class _HeldRepository extends ReservationsRepository {
  _HeldRepository() : super(Dio());
  final calls = <_Submission>[];

  @override
  Future<ReservationDetails> submit({
    required String tripId,
    required String formVersionId,
    required List<Map<String, dynamic>> participants,
    List<Map<String, dynamic>> bookingAnswers = const [],
    List<Map<String, dynamic>> participantAnswers = const [],
    String? idempotencyKey,
  }) {
    final call = _Submission(
      idempotencyKey,
      participants,
      bookingAnswers,
      participantAnswers,
    );
    calls.add(call);
    return call.result.future;
  }
}

ReservationDetails _result({String status = 'pending_review', int seats = 1}) =>
    ReservationDetails(
      id: _reservationId,
      referenceCode: 'SAFRA-LOCAL',
      status: status,
      seatCount: seats,
      submittedAt: DateTime.utc(2026, 12, 20),
      trip: ReservationTripSummary(
        id: _tripId,
        title: _trip.title,
        startsAt: _trip.startsAt,
        endsAt: _trip.endsAt,
        destinationCity: _trip.destinationCity,
      ),
      nextAction: 'Check your reservation for updates.',
    );

class _Harness {
  final repo = _HeldRepository();
  final navigator = GlobalKey<NavigatorState>();
  final boundary = GlobalKey();
  int tripReads = 0;
  int reservationReads = 0;
  int detailReads = 0;

  Future<void> mount(WidgetTester tester, {String locale = 'en'}) async {
    final theme = buildSafraTheme();
    final screenshotTheme = _captureDirectory.isEmpty
        ? theme
        : theme.copyWith(
            textTheme: theme.textTheme.apply(
              fontFamily: 'SafraScreenshot$locale',
            ),
          );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reservationsRepositoryProvider.overrideWithValue(repo),
          myReservationsProvider.overrideWith((_) async {
            reservationReads++;
            return [];
          }),
          tripDetailsProvider(_tripId).overrideWith((_) async {
            tripReads++;
            return _trip;
          }),
          reservationDetailsProvider(_reservationId).overrideWith((_) async {
            detailReads++;
            return null;
          }),
        ],
        child: RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            navigatorKey: navigator,
            theme: screenshotTheme,
            debugShowCheckedModeBanner: false,
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Consumer(
              builder: (_, ref, _) {
                ref.watch(tripDetailsProvider(_tripId));
                ref.watch(myReservationsProvider);
                return const Scaffold(body: Text('Trip shell'));
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> review(
    WidgetTester tester, {
    ReservationSubmissionAttempt? attempt,
    bool group = false,
  }) async {
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => ReviewReservationPage(
            tripId: _tripId,
            trip: _trip,
            formVersionId: 'form-id',
            participants: [
              ParticipantDraft(fullName: 'Amel Benali'),
              if (group) ParticipantDraft(fullName: 'Yacine Benali'),
            ],
            participantAnswersByOrder: [
              [
                {'field_id': 'meal', 'value': 'Vegetarian'},
              ],
              if (group)
                [
                  {'field_id': 'meal', 'value': 'Standard'},
                ],
            ],
            bookingAnswers: const [
              {'field_id': 'document'},
            ],
            bookingFileIds: const {
              'document': ['file-id'],
            },
            attempt: attempt,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _tapSubmit(WidgetTester tester, {bool twice = false}) async {
  final button = find.byType(ElevatedButton);
  await tester.scrollUntilVisible(button, 150);
  await tester.tap(button);
  if (twice) await tester.tap(button);
  await tester.pump();
}

void main() {
  for (final (group, status) in [
    (false, 'pending_review'),
    (true, 'confirmed'),
  ]) {
    for (final systemBack in [false, true]) {
      testWidgets(
        'booking returns to trip and original tab ($group, $status, system Back: $systemBack)',
        (tester) async {
          final repository = _HeldRepository();
          final reservations = <ReservationListItem>[];
          final trip = Trip.fromJson({
            ..._tripData,
            'starts_at': DateTime.now()
                .add(const Duration(days: 30))
                .toIso8601String(),
            'ends_at': DateTime.now()
                .add(const Duration(days: 32))
                .toIso8601String(),
            'allow_companions': group,
          });
          final backend = SessionBackend(
            (_) => (
              200,
              {
                'account_type': 'traveler',
                'account_status': 'active',
                'user_id': 'traveler',
              },
            ),
            stored: {
              'safra.access_token': 'access',
              'safra.refresh_token': 'refresh',
            },
          );
          final container = ProviderContainer(
            overrides: [
              ...offlineTestOverrides(),
              apiClientProvider.overrideWithValue(backend.client),
              reservationsRepositoryProvider.overrideWithValue(repository),
              tripDetailsProvider(_tripId).overrideWith((_) async => trip),
              myReservationsProvider.overrideWith((_) async => reservations),
              notificationsProvider.overrideWith((_) async => []),
              identityProvider.overrideWith(
                (_) async => const Identity(
                  userId: 'traveler',
                  accountType: 'traveler',
                  accountStatus: 'active',
                  email: 'traveler@example.test',
                ),
              ),
              travelerProfileProvider.overrideWith(
                (_) async => const TravelerProfile(fullName: 'Amel Benali'),
              ),
              publicRegistrationFormProvider(_tripId).overrideWith(
                (_) async => RegistrationForm.fromJson({
                  'id': 'form-id',
                  'trip_id': _tripId,
                  'title': 'Registration questions',
                  'fields': [],
                }),
              ),
              reservationDetailsProvider(_reservationId)
                  .overrideWith((_) async => null),
            ],
          );
          final router = buildAppRouter(
            container.read(sessionGateProvider),
            initialLocation: '/traveler?tab=2',
          );
          addTearDown(() {
            router.dispose();
            container.dispose();
            backend.client.close();
          });
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp.router(routerConfig: router),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Alerts'), findsWidgets);
          router.push('/traveler/trip-details?trip_id=$_tripId');
          await tester.pumpAndSettle();
          final request = find.text('Request a place');
          await tester.scrollUntilVisible(request, 200);
          await tester.tap(request);
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byType(TextFormField).first,
            'Amel Benali',
          );
          final accurate = find.byType(CheckboxListTile);
          await tester.ensureVisible(accurate);
          await tester.tap(accurate);
          await tester.pumpAndSettle();

          final next = find.text(
            group ? 'Continue to participants' : 'Review reservation',
          );
          await tester.ensureVisible(next);
          await tester.tap(next);
          await tester.pumpAndSettle();
          if (group) {
            await tester.tap(find.text('Add companion'));
            await tester.pumpAndSettle();
            await tester.enterText(find.byType(TextFormField), 'Yacine Benali');
            await tester.ensureVisible(find.text('Review Reservation'));
            await tester.tap(find.text('Review Reservation'));
            await tester.pumpAndSettle();
          }

          Future<void> back() async {
            if (systemBack) {
              await tester.binding.handlePopRoute();
            } else {
              await tester.tap(find.byIcon(Icons.arrow_back));
            }
            await tester.pump();
          }

          await back();
          await tester.pumpAndSettle();
          expect(
            find.text(group ? 'Yacine Benali' : 'Amel Benali'),
            findsOneWidget,
          );
          final review = group ? find.text('Review Reservation') : next;
          await tester.ensureVisible(review);
          await tester.tap(review);
          await tester.pumpAndSettle();
          await _tapSubmit(tester);
          await back();
          expect(find.byType(ReviewReservationPage), findsOneWidget);
          expect(repository.calls, hasLength(1));
          final submitted = _result(status: status, seats: group ? 2 : 1);
          reservations.add(
            ReservationListItem(
              id: submitted.id,
              referenceCode: submitted.referenceCode,
              tripId: trip.id,
              status: status,
              seatCount: submitted.seatCount,
              submittedAt: submitted.submittedAt,
            ),
          );
          repository.calls.single.result.complete(submitted);
          await tester.pumpAndSettle();
          if (status == 'pending_review') {
            expect(find.byType(RequestSubmittedPage), findsOneWidget);
            if (systemBack) {
              await tester.tap(find.text('View trip & reservation details'));
              await tester.pumpAndSettle();
              expect(find.byType(ReservationDetailsPage), findsOneWidget);
            }
          } else {
            expect(find.byType(ReservationDetailsPage), findsOneWidget);
          }
          await back();
          await tester.pumpAndSettle();
          expect(find.byType(TripDetailsPage), findsOneWidget);
          expect(
            find.byType(RegistrationFormPage, skipOffstage: false),
            findsNothing,
          );
          expect(
            find.byType(ParticipantsPage, skipOffstage: false),
            findsNothing,
          );
          expect(
            find.byType(ReviewReservationPage, skipOffstage: false),
            findsNothing,
          );
          final existing = find.text(
            'View your ${status.replaceAll('_', ' ')} reservation',
          );
          await tester.scrollUntilVisible(existing, 200);
          await tester.tap(existing);
          await tester.pumpAndSettle();
          expect(find.byType(ReservationDetailsPage), findsOneWidget);
          await back();
          await tester.pumpAndSettle();
          expect(find.byType(TripDetailsPage), findsOneWidget);
          await back();
          await tester.pumpAndSettle();
          expect(
            router.routerDelegate.currentConfiguration.uri.toString(),
            '/traveler?tab=2',
          );
          expect(repository.calls, hasLength(1));
        },
      );
    }
  }

  testWidgets(
    'double tap is guarded before rebuild and timeout retry keeps draft and key',
    (tester) async {
      final app = _Harness();
      final attempt = ReservationSubmissionAttempt();
      await app.mount(tester);
      await app.review(tester, attempt: attempt);
      await _tapSubmit(tester, twice: true);
      expect(app.repo.calls, hasLength(1));
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
      await tester.pump(const Duration(seconds: 2));
      expect(app.repo.calls, hasLength(1));
      final first = app.repo.calls.single;
      first.timeout();
      await tester.pumpAndSettle();
      expect(find.text('Amel Benali'), findsOneWidget);
      expect(find.textContaining('Check your connection'), findsOneWidget);
      await _tapSubmit(tester);
      final retry = app.repo.calls.last;
      expect(retry.key, first.key);
      expect(retry.participants, first.participants);
      expect(retry.booking, first.booking);
      expect(retry.answers, first.answers);
      retry.timeout();
      await tester.pumpAndSettle();

      app.navigator.currentState!.pop();
      await tester.pumpAndSettle();
      await app.review(tester, attempt: attempt);
      await _tapSubmit(tester);
      expect(app.repo.calls.last.key, first.key);
      app.repo.calls.last.timeout();
      await tester.pumpAndSettle();

      app.navigator.currentState!.pop();
      await tester.pumpAndSettle();
      await app.review(tester, attempt: ReservationSubmissionAttempt());
      await _tapSubmit(tester);
      expect(app.repo.calls.last.key, isNot(first.key));
      app.repo.calls.last.timeout();
      await tester.pumpAndSettle();
    },
  );

  for (final (status, label) in [
    ('pending_review', 'Pending review'),
    ('confirmed', 'Confirmed'),
    ('waitlisted', 'Waitlisted'),
    ('cancellation_requested', 'Cancellation requested'),
  ]) {
    testWidgets(
      'stale trip accepts backend $status and links to the existing booking',
      (tester) async {
        final app = _Harness();
        await app.mount(tester);
        await app.review(tester);
        await _tapSubmit(tester);
        app.repo.calls.single.result.completeError(
          ReservationSubmissionConflict(
            ReservationConflictKind.active,
            reservationId: _reservationId,
            status: status,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('You already have a reservation for this trip.'),
          findsOneWidget,
        );
        expect(find.text('Status: $label'), findsOneWidget);
        expect(find.byType(ElevatedButton), findsNothing);
        expect(app.tripReads, 2);
        expect(app.reservationReads, 2);
        final action = find.text('View existing reservation');
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<ReservationDetailsPage>(
                find.byType(ReservationDetailsPage),
              )
              .reservationId,
          _reservationId,
        );
        expect(app.detailReads, 1);
        app.navigator.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.text('Amel Benali'), findsOneWidget);
        expect(app.repo.calls, hasLength(1));
      },
    );
  }

  testWidgets(
    'cross-trip key conflict keeps the reviewed answers and stops submission',
    (tester) async {
      final app = _Harness();
      await app.mount(tester);
      await app.review(tester);
      await _tapSubmit(tester);
      app.repo.calls.single.result.completeError(
        const ReservationSubmissionConflict(ReservationConflictKind.keyReused),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'This booking attempt belongs to a different trip.',
        ),
        findsOneWidget,
      );
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.text('Amel Benali'), findsOneWidget);
      expect(app.repo.calls, hasLength(1));
    },
  );

  testWidgets('state conflict permits a manual same-key retry', (tester) async {
    final app = _Harness();
    await app.mount(tester);
    await app.review(tester);
    await _tapSubmit(tester);
    final first = app.repo.calls.single;
    first.result.completeError(
      const ReservationSubmissionConflict(ReservationConflictKind.stateChanged),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Your reservation status changed'),
      findsOneWidget,
    );
    expect(app.repo.calls, hasLength(1));
    await _tapSubmit(tester);
    expect(app.repo.calls.last.key, first.key);
    app.repo.calls.last.result.complete(_result());
    await tester.pumpAndSettle();
    expect(find.byType(RequestSubmittedPage), findsOneWidget);
  });

  testWidgets('successful request removes the filled form from back stack', (
    tester,
  ) async {
    final app = _Harness();
    await app.mount(tester);
    unawaited(
      app.navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Filled form')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await app.review(tester);
    await _tapSubmit(tester);
    app.repo.calls.single.result.complete(_result());
    await tester.pumpAndSettle();
    expect(find.byType(RequestSubmittedPage), findsOneWidget);

    app.navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Trip shell'), findsOneWidget);
    expect(find.text('Filled form'), findsNothing);
    expect(find.byType(ReviewReservationPage), findsNothing);
  });

  testWidgets('a delayed group submission preserves answers and group size', (
    tester,
  ) async {
    final app = _Harness();
    await app.mount(tester);
    await app.review(tester, group: true);
    await _tapSubmit(tester);
    final request = app.repo.calls.single;
    expect(request.participants.map((p) => p['full_name']), [
      'Amel Benali',
      'Yacine Benali',
    ]);
    expect(request.answers.map((answer) => answer['participant_order']), [
      1,
      2,
    ]);
    expect(request.booking.single['file_ids'], ['file-id']);
    request.result.complete(_result(seats: 2));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<RequestSubmittedPage>(find.byType(RequestSubmittedPage))
          .seatCount,
      2,
    );
  });

  testWidgets(
    'late success while leaving review never replaces the previous route',
    (tester) async {
      final app = _Harness();
      await app.mount(tester);
      await app.review(tester);
      await _tapSubmit(tester);
      app.navigator.currentState!.pop();
      app.repo.calls.single.result.complete(_result());
      await tester.pumpAndSettle();
      expect(find.text('Trip shell'), findsOneWidget);
      expect(find.byType(RequestSubmittedPage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'late success under another route waits for an explicit view action',
    (tester) async {
      final app = _Harness();
      await app.mount(tester);
      await app.review(tester);
      await _tapSubmit(tester);
      unawaited(
        app.navigator.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Covering route')),
          ),
        ),
      );
      app.repo.calls.single.result.complete(_result(status: 'rejected'));
      await tester.pumpAndSettle();
      expect(find.text('Covering route'), findsOneWidget);
      app.navigator.currentState!.pop();
      await tester.pumpAndSettle();
      final action = find.text('View trip & reservation details');
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.byType(ReservationDetailsPage), findsOneWidget);
      expect(find.byType(RequestSubmittedPage), findsNothing);
    },
  );

  for (final (locale, message, action, direction) in [
    (
      'en',
      'You already have a reservation for this trip.',
      'View existing reservation',
      TextDirection.ltr,
    ),
    (
      'fr',
      'Vous avez déjà une réservation pour ce voyage.',
      'Voir la réservation existante',
      TextDirection.ltr,
    ),
    (
      'ar',
      'لديك حجز بالفعل لهذه الرحلة.',
      'عرض الحجز الحالي',
      TextDirection.rtl,
    ),
  ]) {
    testWidgets('conflict copy and action are localized in $locale', (
      tester,
    ) async {
      if (_captureDirectory.isNotEmpty) {
        await tester.runAsync(() => _loadScreenshotFonts(locale));
      }
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 780);
      addTearDown(tester.view.reset);
      final app = _Harness();
      await app.mount(tester, locale: locale);
      await app.review(tester, group: true);
      await _tapSubmit(tester);
      app.repo.calls.single.result.completeError(_activeConflict);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      final view = find.text(action);
      await tester.ensureVisible(view);
      await tester.pumpAndSettle();
      expect(Directionality.of(tester.element(view)), direction);
      expect(tester.takeException(), isNull);
      if (_captureDirectory.isNotEmpty) {
        await tester.runAsync(() async {
          final boundary =
              app.boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$_captureDirectory/conflict-$locale.png')
                .writeAsBytes(bytes.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      }
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.ensureVisible(view);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _loadScreenshotFonts(String locale) async {
  final text = FontLoader('SafraScreenshot$locale');
  if (locale == 'ar' && Platform.isWindows) {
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
