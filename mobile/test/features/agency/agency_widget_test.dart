import 'dart:async';

import 'package:mobile/features/agency/agency_repository.dart';

import '../../support/session_backend.dart';

import 'package:mobile/providers/notification_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/presentation/agency_design.dart';
import 'package:mobile/features/agency/presentation/agency_forms.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/agency/presentation/agency_widgets.dart';
import 'package:mobile/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'compact trip card keeps full price on one line and opens details',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final trip = AgencyTrip.fromJson({
        'id': 'trip-1',
        'title': 'Desert journey',
        'description': 'A desert trip',
        'category_code': 'sahara',
        'departure_wilaya_code': '16',
        'departure_city': 'Algiers',
        'departure_location': 'Station',
        'destination_wilaya_code': '01',
        'destination_city': 'Adrar',
        'destination_location': 'Center',
        'starts_at': '2027-01-01T08:00:00Z',
        'ends_at': '2027-01-03T18:00:00Z',
        'duration_days': 3,
        'capacity': 5,
        'allow_companions': false,
        'max_participants_per_reservation': 1,
        'included_services': <String>[],
        'excluded_services': <String>[],
        'status': 'published',
        'price_per_person_dzd': '60.00',
      });
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: AgencyTripCard(trip: trip, onTap: () => opened = true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final price = find.text('60.00 DZD / traveler');
      expect(price, findsOneWidget);
      expect(tester.widget<Text>(price).maxLines, 1);
      expect(find.text('Trip Details'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Trip Details'));
      expect(opened, isTrue);
    },
  );

  testWidgets('agency dashboard keeps its profile visible during refresh', (
    tester,
  ) async {
    final profile = AgencyProfile(
      id: 'agency-1',
      name: 'Nomad Algeria',
      phone: '+213550000000',
      verificationStatus: 'unverified',
    );
    final pending = Completer<AgencyProfile>();
    var calls = 0;
    final container = ProviderContainer(
      overrides: [
        agencyProfileProvider.overrideWith((ref) {
          calls++;
          return calls == 1 ? Future.value(profile) : pending.future;
        }),
        agencyTripsProvider.overrideWith((ref) async => const []),
        agencyRecentReservationsProvider.overrideWith(
          (ref) async => (
            pending: 0,
            confirmedSeats: 0,
            recent: const <AgencyReservation>[],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AgencyDashboardPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Nomad Algeria'), findsOneWidget);
    container.invalidate(agencyProfileProvider);
    await tester.pump();
    expect(find.text('Good morning, Nomad Algeria'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    pending.complete(
      AgencyProfile(
        id: 'agency-1',
        name: 'Nomad Updated',
        phone: '+213550000000',
        verificationStatus: 'unverified',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Nomad Updated'), findsOneWidget);
  });

  testWidgets('uses Trips in the Agency bottom navigation', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationsProvider.overrideWith((ref) async => [])],
        child: const MaterialApp(
          home: Scaffold(body: AgencyBottomBar(currentIndex: 1)),
        ),
      ),
    );

    expect(find.text('Trips'), findsOneWidget);
    expect(find.text('Expedition'), findsNothing);
  });

  testWidgets('renders the agency name in the dashboard greeting', (
    tester,
  ) async {
    final profile = AgencyProfile(
      id: 'agency-1',
      name: 'Nomad Algeria',
      phone: '+213550000000',
      verificationStatus: 'unverified',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyProfileProvider.overrideWith((ref) async => profile),
          agencyTripsProvider.overrideWith((ref) async => const []),
          agencyRecentReservationsProvider.overrideWith(
            (ref) async => (
              pending: 0,
              confirmedSeats: 0,
              recent: const <AgencyReservation>[],
            ),
          ),
        ],
        child: const MaterialApp(home: AgencyDashboardPage()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Good morning, Nomad Algeria'), findsOneWidget);
    final metrics = find.text('Active trips');
    final create = find.widgetWithText(FilledButton, 'Create New Expedition');
    final trips = find.text('Active Trips');
    expect(
      tester.getTopLeft(metrics).dy,
      lessThan(tester.getTopLeft(create).dy),
    );
    expect(tester.getTopLeft(create).dy, lessThan(tester.getTopLeft(trips).dy));
  });

  testWidgets(
    'refreshes the dashboard recent request status after a decision',
    (tester) async {
      final profile = AgencyProfile(
        id: 'agency-1',
        name: 'Nomad Algeria',
        phone: '+213550000000',
        verificationStatus: 'unverified',
      );

      final trip = AgencyTrip.fromJson({
        'id': 'trip-1',
        'title': 'Timimoun Trek',
        'description': 'A desert trip',
        'category_code': 'sahara',
        'departure_wilaya_code': '16',
        'departure_city': 'Algiers',
        'departure_location': 'Ruisseau',
        'destination_wilaya_code': '01',
        'destination_city': 'Adrar',
        'destination_location': 'Timimoun',
        'starts_at': '2026-12-01T08:00:00Z',
        'ends_at': '2026-12-02T18:00:00Z',
        'duration_days': 2,
        'capacity': 20,
        'allow_companions': false,
        'max_participants_per_reservation': 1,
        'included_services': <String>[],
        'excluded_services': <String>[],
        'status': 'published',
        'price_per_person_dzd': '10000.00',
      });

      var reservationStatus = 'pending_review';
      AgencyReservation reservation() => AgencyReservation.fromListJson({
        'id': 'reservation-1',
        'reference_code': 'SFR-0001',
        'status': reservationStatus,
        'seat_count': 1,
        'submitted_at': '2026-11-26T10:00:00Z',
        'trip_id': 'trip-1',
        'booker_user_id': 'traveler-1',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agencyProfileProvider.overrideWith((ref) async => profile),
            agencyTripsProvider.overrideWith((ref) async => [trip]),
            agencyRecentReservationsProvider.overrideWith(
              (ref) async =>
                  (pending: 1, confirmedSeats: 0, recent: [reservation()]),
            ),
          ],
          child: const MaterialApp(home: AgencyDashboardPage()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AgencyStatusBadge && widget.status == 'pending_review',
        ),
        findsOneWidget,
      );

      reservationStatus = 'confirmed';
      // Re-invalidation is the same operation performed by the mutation
      // controller after the backend decision succeeds.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgencyDashboardPage)),
      );
      container.invalidate(agencyRecentReservationsProvider);
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AgencyStatusBadge && widget.status == 'confirmed',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'published form loads saved questions and offers add, save and publish',
    (tester) async {
      var response = <String, dynamic>{
        'revision': 'r1',
        'id': 'v1',
        'trip_id': 't',
        'version_number': 1,
        'title': 'Documents',
        'version_status': 'published',
        'is_current': true,
        'fields': [
          {
            'id': 'f1',
            'field_key': 'proof',
            'label': 'Evidence',
            'field_type': 'file',
            'answer_scope': 'booking',
            'is_required': true,
            'sort_order': 0,
            'is_active': true,
            'allowed_mime_types': ['application/pdf'],
            'max_file_count': 2,
            'validation_json': {'max_size_bytes': 5000},
            'help_text': 'Travel documents',
          },
        ],
      };
      final form = AgencyForm.fromJson(response);
      final snapshot = AgencyFormFieldDraft.fromModel(form.fields.single)
          .toJson(0);
      expect(snapshot['allowed_mime_types'], ['application/pdf']);
      expect(snapshot['max_file_count'], 2);
      expect(snapshot['help_text'], 'Travel documents');
      expect(snapshot['validation_json'], {'max_size_bytes': 5000});
      final backend = SessionBackend((request) {
        if (request.method == 'PUT') {
          final changes = request.data as Map;
          expect(changes['expected_revision'], 'r1');
          expect(changes['fields'][0], snapshot);
          expect(changes['fields'][1]['label'], 'New question');
          response = {
            ...response,
            'fields': changes['fields'],
            'id': 'v2',
            'revision': 'r2',
            'version_status': 'draft',
          };
        } else if (request.method == 'POST') {
          expect(request.uri.queryParameters['expected_revision'], 'r2');
          response = {
            ...response,
            'revision': 'r3',
            'version_status': 'published',
          };
        }
        return (200, response);
      });
      addTearDown(backend.client.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agencyRepositoryProvider.overrideWithValue(
              AgencyRepository(backend.client),
            ),
          ],
          child: const MaterialApp(home: AgencyFormBuilderPage(tripId: 't')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Evidence'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Evidence'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Add question field'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Add question field'));
      await tester.pump();
      expect(find.text('New question'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Save draft'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Save draft'),
            )
            .onPressed,
        isNotNull,
      );
      await tester.scrollUntilVisible(
        find.text('Publish registration form'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publish registration form'));
      await tester.pumpAndSettle();
      expect(backend.requests.where((r) => r.method == 'PUT'), hasLength(1));
      expect(backend.requests.where((r) => r.method == 'POST'), hasLength(1));
      expect(response['version_status'], 'published');
    },
  );

  testWidgets(
    'French form editor localizes actions and keeps saved question text',
    (tester) async {
      final form = AgencyForm.fromJson({
        'id': 'v1',
        'trip_id': 't',
        'version_number': 1,
        'title': 'Documents',
        'version_status': 'published',
        'is_current': true,
        'fields': [
          {
            'id': 'f1',
            'field_key': 'proof',
            'label': 'Evidence',
            'field_type': 'text',
            'answer_scope': 'booking',
            'is_required': true,
            'sort_order': 0,
            'is_active': true,
          },
        ],
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agencyFormProvider('t').overrideWith((ref) async => form),
          ],
          child: const MaterialApp(
            locale: Locale('fr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: AgencyFormBuilderPage(tripId: 't'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Questions d\'inscription'), findsOneWidget);
      expect(
        find.text(
          'Publiez les modifications pour mettre à jour les questions des nouvelles réservations.',
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Evidence'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Evidence'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Enregistrer le brouillon'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Enregistrer le brouillon'), findsOneWidget);
    },
  );

  testWidgets(
    'agency sees the historical label and submitted file on a reservation',
    (tester) async {
      final reservation = AgencyReservation.fromDetailJson({
        'id': 'r',
        'reference_code': 'REF',
        'status': 'confirmed',
        'seat_count': 1,
        'submitted_at': '2026-12-01T12:00:00Z',
        'trip': {'id': 't', 'title': 'Expedition'},
        'participants': [
          {
            'id': 'p',
            'participant_order': 1,
            'full_name': 'Sample Traveler',
            'is_primary': true,
          },
        ],
        'form': {
          'fields': [
            {'id': 'q', 'label': 'Original document question'},
          ],
        },
        'answers': [
          {
            'field_id': 'q',
            'participant_order': 1,
            'file_ids': ['f'],
            'files': [
              {
                'id': 'f',
                'filename': 'travel.pdf',
                'mime_type': 'application/pdf',
                'size_bytes': 2048,
              },
            ],
          },
        ],
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agencyReservationProvider('r')
                .overrideWith((ref) async => reservation),
          ],
          child: const MaterialApp(
            home: AgencyReservationDetailPage(reservationId: 'r'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Original document question'), findsOneWidget);
      expect(find.text('travel.pdf'), findsOneWidget);
      expect(find.text('application/pdf / 2.0 KB'), findsOneWidget);
      expect(find.byTooltip('Download attachment'), findsOneWidget);
    },
  );

  testWidgets('renders an empty Agency trips state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [notificationsProvider.overrideWith((ref) async => [])],
        child: const MaterialApp(home: AgencyTripsPage()),
      ),
    );

    await tester.pump();
    expect(find.text('My Expeditions'), findsOneWidget);
  });

  testWidgets('shows the trip editor form', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AgencyTripEditorForm(onSubmit: (_) async {})),
      ),
    );

    expect(find.text('Trip title'), findsOneWidget);
  });
}
