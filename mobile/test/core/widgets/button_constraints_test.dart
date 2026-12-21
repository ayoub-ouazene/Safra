import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/features/explore/remote_trip_card.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/l10n/app_localizations.dart';

void main() {
  testWidgets('outlined buttons have finite constraints inside a row', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildSafraTheme(),
        home: Scaffold(
          body: Row(
            children: [
              const Expanded(child: Text('Price')),
              OutlinedButton(onPressed: () {}, child: const Text('Details')),
            ],
          ),
        ),
      ),
    );

    final button = tester.renderObject<RenderBox>(find.byType(OutlinedButton));
    expect(button.hasSize, isTrue);
    expect(button.size.width.isFinite, isTrue);
    expect(button.size.height.isFinite, isTrue);
  });

  testWidgets('RemoteTripCard renders at mobile and web widths', (
    tester,
  ) async {
    final trip = Trip.fromJson({
      'id': 'trip',
      'title': 'Sahara escape',
      'description': 'A short trip',
      'category_code': 'sahara',
      'departure_wilaya_code': '16',
      'departure_city': 'Algiers',
      'departure_location': 'Station',
      'destination_wilaya_code': '01',
      'destination_city': 'Adrar',
      'destination_location': 'Centre',
      'starts_at': '2030-01-01T08:00:00Z',
      'ends_at': '2030-01-02T08:00:00Z',
      'duration_days': 2,
      'price_per_person_dzd': '12000',
      'capacity': 10,
      'allow_companions': false,
      'max_participants_per_reservation': 1,
      'included_services': <String>[],
      'excluded_services': <String>[],
      'schedule_description': null,
      'requirements_description': null,
      'status': 'published',
      'published_at': '2029-12-01T08:00:00Z',
      'available_seats': 7,
    });
    final result = TripSearchResult(
      trip: trip,
      confirmedSeats: 3,
      availableSeats: 7,
      agencyName: 'Atlas Travel',
      agencyVerificationStatus: 'unverified',
    );

    for (final width in [360.0, 390.0, 430.0, 1024.0]) {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildSafraTheme(),
          home: Scaffold(
            body: ListView(children: [RemoteTripCard(result: result)]),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Details'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
      final price = tester.renderObject<RenderParagraph>(
        find.text('12000 DZD / person'),
      );
      expect(price.maxLines, 1);
      expect(price.didExceedMaxLines, isFalse);
      expect(find.byTooltip('Share trip'), findsOneWidget);
    }
    tester.view.physicalSize = const Size(360, 1000);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: buildSafraTheme(),
        home: Scaffold(
          body: ListView(children: [RemoteTripCard(result: result)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('مشاركة الرحلة'), findsOneWidget);
    addTearDown(tester.view.reset);
  });
}
