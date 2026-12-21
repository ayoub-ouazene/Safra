import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/agency/checkin/checkin_page.dart';
import 'package:mobile/features/agency/checkin/checkin_repository.dart';

class FakeCheckinRepository extends CheckinRepository {
  FakeCheckinRepository() : super(ApiClient(dio: Dio()));
  String state = 'not_started';
  bool checkedIn = false;

  @override
  Future<CheckinSummary> summary(
    String tripId, {
    String? query,
    String? attendance,
    int offset = 0,
  }) async {
    final person = CheckinPerson(
      'person',
      'Test Traveler',
      true,
      1,
      checkedIn ? DateTime.utc(2027, 1, 1, 10) : null,
    );
    return CheckinSummary(state, 'Desert journey', 1, checkedIn ? 1 : 0, 1, [
      person,
    ]);
  }

  @override
  Future<void> start(String tripId) async {
    state = 'open';
  }

  @override
  Future<void> end(String tripId) async {
    state = 'ended';
  }

  @override
  Future<CheckinResult> mark(String tripId, String personId) async {
    checkedIn = true;
    return const CheckinResult('checked_in', 'Test Traveler');
  }

  @override
  Future<void> undo(String tripId, String personId) async {
    checkedIn = false;
  }
}

void main() {
  testWidgets('attendance filters stay in one row on a narrow RTL screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          checkinRepositoryProvider.overrideWithValue(FakeCheckinRepository()),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: AgencyCheckinPage(tripId: 'trip'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final all = find.widgetWithText(OutlinedButton, 'All');
    final present = find.widgetWithText(OutlinedButton, 'Checked in');
    final absent = find.widgetWithText(OutlinedButton, 'Not checked in');
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    final allY = tester.getTopLeft(all).dy;
    expect((tester.getTopLeft(present).dy - allY).abs(), lessThan(1));
    expect((tester.getTopLeft(absent).dy - allY).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('agency starts check-in and corrects traveler attendance', (
    tester,
  ) async {
    final repository = FakeCheckinRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [checkinRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: AgencyCheckinPage(tripId: 'trip')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Start check-in'), findsOneWidget);
    await tester.tap(find.text('Start check-in'));
    await tester.pumpAndSettle();
    expect(find.text('Scan trip ticket'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Mark checked in'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mark checked in'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('checkinPresentCount'))).data,
      '1',
    );
    await tester.ensureVisible(find.byTooltip('Undo check-in'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Undo check-in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('checkinPresentCount'))).data,
      '0',
    );
    expect(tester.takeException(), isNull);
  });
}
