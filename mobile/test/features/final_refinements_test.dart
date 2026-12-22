import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/profile/traveler_contact_fields.dart';
import 'package:mobile/features/booking_form/dynamic_answers.dart'
    show normalizedFormPhone;
import 'package:mobile/features/auth/register_traveler_page.dart';
import 'package:mobile/features/agency/agency_catalogs.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/features/auth/verify_email_page.dart';

import '../support/session_backend.dart';
import '../support/registration_responses.dart';
import '../support/offline_test_overrides.dart';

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
      expect(normalizedAlgerianPhone('0955123456'), isNull);
      expect(normalizedAlgerianPhone('+213955123456'), isNull);
      expect(normalizedFormPhone('0955123456'), isNull);
      expect(normalizedFormPhone('+213955123456'), isNull);
    },
  );

  testWidgets(
    'traveler registration needs both names, birth date, residence and matching passwords',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            residenceWilayasProvider.overrideWith(
              (ref) async => [
                const AgencyCatalogOption(code: '16', label: 'Algiers'),
              ],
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
        'Enter your password again',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
    },
  );

  testWidgets(
    'traveler signup preserves contact details and authenticates after the OTP',
    (tester) async {
      final backend = SessionBackend(
        (request) => switch (request.path) {
          '/auth/register/traveler' => (
            202,
            registrationResponse(started: true),
          ),
          '/auth/registrations/registration/verify' => (
            201,
            registrationAuth('traveler'),
          ),
          '/auth/session' => (
            200,
            {
              'user_id': 'traveler',
              'account_type': 'traveler',
              'account_status': 'active',
            },
          ),
          '/trips' => (200, {'items': []}),
          _ => (404, {}),
        },
      );
      addTearDown(backend.client.close);
      final sessions = <bool>[];
      final listener = backend.client.sessionChanges.listen(sessions.add);
      addTearDown(listener.cancel);
      await tester.binding.setSurfaceSize(const Size(420, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(backend.client),
          ...offlineTestOverrides(),
          residenceWilayasProvider.overrideWith(
            (ref) async => [
              const AgencyCatalogOption(code: '16', label: 'Algiers'),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SafraApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = container.read(appRouterProvider);
      router.go('/register/traveler');
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      const password = 'fixture-only-password';
      final values = [
        'Ania',
        'Amari',
        'ania@example.com',
        '0555 12 34 56',
        password,
        password,
      ];
      for (var i = 0; i < values.length; i++) {
        await tester.enterText(fields.at(i), values[i]);
      }
      await tester.tap(find.text('Choose date'));
      await tester.pumpAndSettle();
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.initialDate, picker.lastDate);
      final selected = picker.initialDate!;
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
        'email': 'ania@example.com',
        'phone_e164': '+213555123456',
        'date_of_birth': calendarDate(selected),
        'home_wilaya_code': '16',
        'password': password,
      });
      expect(sessions, isEmpty);
      expect(find.byType(VerifyEmailPage), findsOneWidget);
      final otp = find.byKey(const ValueKey('registration-otp'));
      await tester.ensureVisible(otp);
      await tester.enterText(otp, '012345');
      await tester.pump();
      final verify = find.widgetWithText(ElevatedButton, 'Verify email');
      await tester.ensureVisible(verify);
      await tester.tap(verify);
      await tester.pumpAndSettle();
      expect(sessions, [true]);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/traveler');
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
