import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/features/agency/pricing/pricing_models.dart';
import 'package:mobile/features/agency/pricing/pricing_workbench.dart';
import 'package:mobile/l10n/app_localizations.dart';

PricingEstimate result([String price = '4000.00']) {
  Map<String, dynamic> scenario(int n) => {
    'travelers': n,
    'revenue': '120000.00',
    'total_cost': '90000.00',
    'profit': '30000.00',
    'reserve': '0.00',
    'fees': '0.00',
    'suggested_price': price,
  };
  return PricingEstimate.fromJson({
    'suggested_price': price,
    'selling_price': price,
    'fixed_cost': '60000.00',
    'variable_cost_per_traveler': '1000.00',
    'break_even_travelers': 20,
    'target_travelers': 30,
    'current': scenario(30),
    'scenarios': [scenario(20), scenario(30), scenario(40)],
    'warnings': <String>[],
  });
}

Future<void> mount(
  WidgetTester tester,
  EstimateBudget calculate, {
  String language = 'en',
  double scale = 1,
  Future<void> Function(String, int)? create,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildSafraTheme(),
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: PricingWorkbench(
          estimate: calculate,
          onCreate: create ?? (_, _) async {},
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: .4);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('editing capacity preserves the paying traveler count', (
    tester,
  ) async {
    await mount(tester, (_) async => result());
    final capacity = find.byKey(const Key('pricing-capacity'));
    final travelers = find.byKey(const Key('pricing-travelers'));
    await reveal(tester, travelers);
    await tester.enterText(travelers, '30');
    await reveal(tester, capacity);
    for (final value in ['5', '50', '20']) {
      await tester.enterText(capacity, value);
      await tester.pump();
      expect(tester.widget<TextFormField>(travelers).controller!.text, '30');
    }
    expect(find.textContaining('≤'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  test('money and count inputs respect locale and reject malformed values', () {
    expect(pricingAmount('2,500.75', 'en'), '2500.75');
    expect(pricingAmount('2 500,75', 'fr'), '2500.75');
    expect(pricingAmount('٢٬٥٠٠٫٧٥', 'ar'), '2500.75');
    expect(pricingCount('٤٠'), 40);
    for (final text in ['-1', 'NaN', '12e2', '1.001', '1000000001']) {
      expect(pricingAmount(text, 'en'), isNull);
    }
    expect(pricingCount('0'), isNull);
    expect(pricingCount('501'), isNull);
    expect(pricingCount('2.5'), isNull);
    expect(pricingAmount('31', 'en', max: 30), isNull);
  });

  for (final language in ['en', 'fr', 'ar']) {
    testWidgets('$language works on a narrow screen with large text', (
      tester,
    ) async {
      await mount(
        tester,
        (_) async => result(),
        language: language,
        scale: 1.4,
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, -650));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.byType(PricingWorkbench))),
        language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
    });
  }

  testWidgets('valid capacity changes are debounced and keep attendance', (
    tester,
  ) async {
    final requests = <Map<String, dynamic>>[];
    await mount(tester, (payload) async {
      requests.add(payload);
      return result();
    });
    expect(requests.length, 1);
    final field = find.byKey(const Key('pricing-capacity'));
    await reveal(tester, field);
    await tester.enterText(field, '45');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(field, '50');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(requests.length, 2);
    expect(requests.last['travelers'], 30);
    expect(requests.last['capacity'], 50);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('late responses cannot replace a newer estimate', (tester) async {
    final requests = <Completer<PricingEstimate>>[];
    await mount(tester, (_) {
      final c = Completer<PricingEstimate>();
      requests.add(c);
      return c.future;
    });
    final field = find.byKey(const Key('pricing-capacity'));
    await reveal(tester, field);
    await tester.enterText(field, '35');
    await tester.pump(const Duration(milliseconds: 500));
    expect(requests.length, 2);
    requests[1].complete(result('5000.00'));
    await tester.pumpAndSettle();
    requests[0].complete(result('9000.00'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, 1000));
    await tester.pumpAndSettle();
    expect(find.textContaining('5,000.00'), findsWidgets);
    expect(find.textContaining('9,000.00'), findsNothing);
  });

  testWidgets(
    'one-place trips remain valid and invalid counts do not reach the API',
    (tester) async {
      final requests = <Map<String, dynamic>>[];
      await mount(tester, (payload) async {
        requests.add(payload);
        return result();
      });
      final field = find.byKey(const Key('pricing-capacity'));
      await reveal(tester, field);
      final travelers = find.byKey(const Key('pricing-travelers'));
      await reveal(tester, travelers);
      await tester.enterText(travelers, '1');
      await reveal(tester, field);
      await tester.enterText(field, '1');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(requests.last['travelers'], 1);
      expect(tester.takeException(), isNull);
      final count = requests.length;
      await tester.enterText(field, '0');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(requests.length, count);
      await reveal(tester, find.byKey(const Key('pricing-create')));
      final create = tester.widget<FilledButton>(
        find.byKey(const Key('pricing-create')),
      );
      expect(create.onPressed, isNull);
    },
  );

  testWidgets(
    'manual selling price uses exact decimals and rejects negative input',
    (tester) async {
      final requests = <Map<String, dynamic>>[];
      await mount(tester, (payload) async {
        requests.add(payload);
        return result();
      });
      await reveal(tester, find.byType(SwitchListTile));
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      final selling = find.byKey(const Key('pricing-selling'));
      await reveal(tester, selling);
      await tester.enterText(selling, '2500.75');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(requests.last['selling_price'], '2500.75');
      final count = requests.length;
      await tester.enterText(selling, '-1');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(requests.length, count);
    },
  );

  testWidgets('connection error preserves the budget and retry recalculates', (
    tester,
  ) async {
    var fail = true;
    final requests = <Map<String, dynamic>>[];
    await mount(tester, (payload) async {
      requests.add(payload);
      if (fail) throw StateError('offline');
      return result();
    });
    expect(find.textContaining('Could not calculate'), findsOneWidget);
    fail = false;
    await reveal(tester, find.text('Recalculate'));
    await tester.tap(find.text('Recalculate'));
    await tester.pumpAndSettle();
    expect(requests.last['travelers'], 30);
    expect(requests.last['costs'], (requests.first['costs']));
    expect(find.textContaining('Could not calculate'), findsNothing);
  });

  testWidgets(
    'cost editor supports quantities and hands chosen price to draft',
    (tester) async {
      final requests = <Map<String, dynamic>>[];
      String? draftPrice;
      int? draftCapacity;
      await mount(
        tester,
        (payload) async {
          requests.add(payload);
          return result();
        },
        create: (p, c) async {
          draftPrice = p;
          draftCapacity = c;
        },
      );
      final add = find.byTooltip('Add a cost');
      await reveal(tester, add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(fields.at(0), 'Hotel');
      await tester.enterText(fields.at(1), '1500');
      await tester.enterText(fields.at(2), '2');
      await Scrollable.ensureVisible(
        tester.element(find.text('Save cost')),
        alignment: .5,
      );
      await tester.tap(find.text('Save cost'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      final costs = requests.last['costs'] as List;
      expect(costs.last, {
        'name': 'Hotel',
        'basis': 'fixed',
        'unit_cost': '1500.00',
        'quantity': 2,
      });
      final create = find.byKey(const Key('pricing-create'));
      await reveal(tester, create);
      await tester.tap(create);
      await tester.pumpAndSettle();
      expect(draftPrice, '4000.00');
      expect(draftCapacity, 40);
    },
  );
}
