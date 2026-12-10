import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/auth/auth_cubit.dart';
import 'package:mobile/features/agency/agency_catalog_cubit.dart';
import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/profile/traveler_contact_fields.dart';
import 'package:mobile/features/auth/register_traveler_page.dart';
import 'package:mobile/features/agency/agency_catalogs.dart';

import '../support/session_backend.dart';

void main() {
  test(
    'Algerian phone formats normalize without accepting foreign numbers',
    () {
      for (final phone in [
        '0555123456',
        '+213 555 12 34 56',
        '00213555123456',
      ]) {
        expect(normalizedAlgerianPhone(phone), '+213555123456');
      }
      expect(normalizedAlgerianPhone('021123456'), '+21321123456');
      expect(normalizedAlgerianPhone('+33555123456'), isNull);
    },
  );

  testWidgets(
    'traveler registration needs both names, birth date, residence and matching passwords',
    (tester) async {
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => AuthCubit(AuthRepository(Dio()))),
            BlocProvider(
              create: (_) => AgencyCatalogCubit(
                wilayaLoader: () async => [
                  const AgencyCatalogOption(code: '16', label: 'Algiers'),
                ],
                categoryLoader: () async => [],
              )..load(),
            ),
          ],
          child: const MaterialApp(home: RegisterTravelerPage()),
        ),
      );
      await tester.pumpAndSettle();
      final form = tester.state<FormState>(find.byType(Form));
      expect(form.validate(), isFalse);
      await tester.pump();
      for (final label in [
        'Enter your first name',
        'Enter your last name',
        'Choose your date of birth',
        'Choose your wilaya',
        'Passwords must match',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
    },
  );

  testWidgets(
    'traveler signup submits the selected contact details and opens a session',
    (tester) async {
      final backend = SessionBackend(
        (request) => (
          201,
          {
            'access_token': 'fixture-access',
            'refresh_token': 'fixture-refresh',
            'account_type': 'traveler',
            'expires_in': 600,
          },
        ),
      );
      addTearDown(backend.client.close);
      final sessions = <bool>[];
      final listener = backend.client.sessionChanges.listen(sessions.add);
      addTearDown(listener.cancel);
      await tester.binding.setSurfaceSize(const Size(420, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => AuthCubit(AuthRepository(backend.client)),
            ),
            BlocProvider(
              create: (_) => AgencyCatalogCubit(
                wilayaLoader: () async => [
                  const AgencyCatalogOption(code: '16', label: 'Algiers'),
                ],
                categoryLoader: () async => [],
              )..load(),
            ),
          ],
          child: const MaterialApp(home: RegisterTravelerPage()),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      const password = 'fixture-only-password';
      final values = [
        'Ania',
        'Amari',
        'ania@example.test',
        '0555 12 34 56',
        password,
        password,
      ];
      for (var i = 0; i < values.length; i++) {
        await tester.enterText(fields.at(i), values[i]);
      }
      await tester.tap(find.text('Choose date'));
      await tester.pumpAndSettle();
      final selected = tester
          .widget<DatePickerDialog>(find.byType(DatePickerDialog))
          .initialDate!;
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('16 - Algiers').last);
      await tester.pumpAndSettle();
      final submit = find.text('Create traveler account');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      final request = backend.requests.single;
      expect(request.path, '/auth/register/traveler');
      expect(request.data, {
        'first_name': 'Ania',
        'last_name': 'Amari',
        'email': 'ania@example.test',
        'phone_e164': '+213555123456',
        'date_of_birth': calendarDate(selected),
        'home_wilaya_code': '16',
        'password': password,
      });
      expect(sessions, [true]);
    },
  );

  testWidgets(
    'save question stays reachable above Android navigation and keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      tester.view.viewPadding = const FakeViewPadding(bottom: 32, top: 28);
      tester.view.padding = const FakeViewPadding(bottom: 32, top: 28);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agencyFormProvider('trip').overrideWith(
              (ref) async => const AgencyForm(
                tripId: 'trip',
                versionNumber: 1,
                title: 'Traveler questions',
                instructions: null,
                versionStatus: 'draft',
                isCurrent: false,
                fields: [],
              ),
            ),
          ],
          child: const MaterialApp(home: AgencyFormBuilderPage(tripId: 'trip')),
        ),
      );
      await tester.pumpAndSettle();
      final add = find.text('Add question field');
      await tester.scrollUntilVisible(
        add,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(add);
      await tester.pumpAndSettle();
      for (final keyboard in [0.0, 280.0]) {
        final question = find.text('New question');
        await tester.ensureVisible(question);
        await tester.tap(question);
        await tester.pumpAndSettle();
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
        tester.view.padding = FakeViewPadding(
          top: 28,
          bottom: keyboard == 0 ? 32 : 0,
        );
        await tester.pumpAndSettle();
        final save = find.widgetWithText(FilledButton, 'Save question');
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomRight(save).dy,
          lessThanOrEqualTo(640 - (keyboard == 0 ? 32 : keyboard)),
        );
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(save, findsNothing);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
