import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/presentation/agency_forms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'counts inclusive Algerian calendar dates independently of device timezone',
    () {
      for (final (start, end, days) in [
        ('2030-12-10T00:00:00+01:00', '2030-12-10T20:00:00+01:00', 1),
        ('2030-12-10T21:59:00Z', '2030-12-10T23:00:00Z', 2),
        ('2030-12-10T12:00:00Z', '2030-12-15T12:00:00Z', 6),
        ('2030-12-30T12:00:00Z', '2031-01-02T12:00:00Z', 4),
        ('2028-02-28T12:00:00Z', '2028-03-01T12:00:00Z', 3),
        ('2030-03-30T23:00:00+01:00', '2030-04-01T01:00:00+02:00', 3),
      ]) {
        expect(
          expeditionDurationDays(DateTime.parse(start), DateTime.parse(end)),
          days,
        );
      }
    },
  );

  for (final editing in [false, true]) {
    testWidgets(
      editing
          ? 'edit recalculates a legacy duration and preserves services'
          : 'create requires dates and submits their calculated duration',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(650, 2500);
        addTearDown(tester.view.reset);
        final year = DateTime.now().year + 1;
        final initial = DateTime.utc(year, 1, 10, 8);
        final trip = AgencyTrip.fromJson({
          'id': 'draft',
          'title': 'Trek',
          'description': 'Desert trek',
          'category_code': 'sahara',
          'departure_wilaya_code': '16',
          'departure_city': 'Algiers',
          'departure_location': 'Station',
          'destination_wilaya_code': '01',
          'destination_city': 'Adrar',
          'destination_location': 'Centre',
          'starts_at': initial.toIso8601String(),
          'ends_at': initial.add(const Duration(days: 1)).toIso8601String(),
          'duration_days': 9,
          'price_per_person_dzd': '1000',
          'capacity': 8,
          'allow_companions': false,
          'max_participants_per_reservation': 1,
          'included_services': ['Guide'],
          'excluded_services': ['Lunch'],
          'status': 'draft',
        });
        // Supply the real bundled catalogs synchronously to the widget test's asset channel.
        final assets = <String, ByteData>{};
        for (final key in [
          'assets/data/wilayas.json',
          'assets/data/trip_categories.json',
        ]) {
          assets[key] = (await tester.runAsync(() => rootBundle.load(key)))!;
          rootBundle.evict(key);
        }
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMessageHandler('flutter/assets', (message) async {
          final name = const StringCodec().decodeMessage(message);
          return assets[name];
        });
        addTearDown(
          () => messenger.setMockMessageHandler('flutter/assets', null),
        );
        Map<String, dynamic>? saved;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AgencyTripEditorForm(
                trip: editing ? trip : null,
                onSubmit: (data) async {
                  saved = data.toJson();
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Finder field(String label) => find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == label,
        );
        expect(field('Duration in days'), findsNothing);
        final submit = find.text(editing ? 'Save changes' : 'Create draft');
        Future<void> select(String label, DateTime day) async {
          final button = find.widgetWithText(OutlinedButton, label);
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pumpAndSettle();
          final picker = tester.widget<CalendarDatePicker>(
            find.byType(CalendarDatePicker),
          );
          expect(day.isBefore(picker.firstDate), isFalse);
          picker.onDateChanged(day);
          await tester.tap(find.text('OK'));
          await tester.pumpAndSettle();
        }

        if (editing) {
          expect(find.text('2'), findsOneWidget);
        } else {
          expect(find.text('Select start and end dates'), findsOneWidget);
          await tester.tap(submit);
          await tester.pumpAndSettle();
          expect(
            find.text('Both start and end dates are required.'),
            findsOneWidget,
          );
          expect(saved, isNull);
          for (final (label, value) in [
            ('Trip title', 'Trek'),
            ('Description', 'Desert trek'),
            ('Departure city', 'Algiers'),
            ('Departure location', 'Station'),
            ('Destination city', 'Adrar'),
            ('Destination location', 'Centre'),
            ('Price (DZD)', '1000'),
            ('Capacity', '8'),
          ]) {
            await tester.enterText(field(label), value);
          }
          for (final (index, code) in [(0, 'sahara'), (1, '16'), (2, '01')]) {
            final dropdown = tester.widget<DropdownButtonFormField<String>>(
              find.byType(DropdownButtonFormField<String>).at(index),
            );
            final state = tester.state<FormFieldState<String>>(
              find.byWidget(dropdown),
            );
            state.didChange(code);
            await tester.pump();
          }
          await select('Starts', DateTime(year, 1, 10));
          expect(find.text('Select start and end dates'), findsOneWidget);
          await select('Ends', DateTime(year, 1, 11));
          expect(find.text('2'), findsOneWidget);
        }
        await select('Starts: 10/1/$year', DateTime(year, 1, 12));
        expect(
          find.text('End date must not be before the start date.'),
          findsOneWidget,
        );
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(saved, isNull);
        await select('Ends: 11/1/$year', DateTime(year, 1, 12));
        expect(find.text('1'), findsOneWidget);
        await select('Ends: 12/1/$year', DateTime(year, 1, 17));
        expect(find.text('6'), findsOneWidget);
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(saved?['duration_days'], 6);
        expect(
          DateTime.parse(saved!['starts_at'] as String),
          DateTime.utc(year, 1, 11, 23),
        );
        if (editing) expect(saved!['included_services'], ['Guide']);
      },
    );
  }
}
