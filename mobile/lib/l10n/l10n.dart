import 'package:flutter/widgets.dart';

import 'app_localizations.dart';

extension SafraLocalizations on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? lookupAppLocalizations(const Locale('en'));
}

extension PublishedTripFieldLabels on AppLocalizations {
  String? publishedTripField(String field) => switch (field) {
    'title' => uiTripTitle,
    'description' => publishedTripDescription,
    'starts_at' => publishedTripDeparture,
    'ends_at' => publishedTripReturn,
    'departure_wilaya_code' => publishedTripDepartureWilaya,
    'departure_city' => publishedTripDepartureCity,
    'departure_location' => publishedTripMeetingPoint,
    'destination_wilaya_code' => publishedTripDestinationWilaya,
    'destination_city' => publishedTripDestinationCity,
    'destination_location' => publishedTripDestinationLocation,
    'departure_latitude' || 'departure_longitude' => tripMapDeparture,
    'destination_latitude' || 'destination_longitude' => tripMapDestination,
    _ => null,
  };
}
