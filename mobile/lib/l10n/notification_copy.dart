import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'translation_lookup.dart';
import 'ui_translation.dart';

/// Localizes the system notification templates emitted by the backend.
/// Agency announcements and free-text reasons remain as written.
String localizedNotificationTitle(
  BuildContext context,
  String type,
  String title,
) {
  if (type == 'trip_announcement' || type.isEmpty) return title;
  return translateUi(context, title);
}

String localizedNotificationBody(
  BuildContext context,
  String type,
  String body,
) {
  final l10n = AppLocalizations.of(context);
  if (l10n == null || l10n.localeName == 'en') return body;
  RegExpMatch? match;

  if (type == 'trip_cancelled') {
    match = RegExp(r"^The trip '(.+)' has been cancelled by the agency\.$")
        .firstMatch(body);
    if (match != null) return l10n.notificationTripCancelled(match.group(1)!);
  }
  if (type == 'reservation_cancellation_requested') {
    match = RegExp(r'^A cancellation request was submitted for (.+)\.$')
        .firstMatch(body);
    if (match != null) {
      return l10n.notificationCancellationSubmitted(match.group(1)!);
    }
  }
  if (type == 'reservation_cancelled_by_traveler') {
    match = RegExp(r'^Your reservation for (.+) was cancelled\.$')
        .firstMatch(body);
    if (match != null) {
      return l10n.notificationReservationCancelled(match.group(1)!);
    }
  }
  if (type == 'reservation_submitted') {
    match = RegExp(r'^([A-Z0-9]+) was submitted for (.+)\.$').firstMatch(body);
    if (match != null) {
      return l10n.notificationNewRequest(match.group(1)!, match.group(2)!);
    }
  }
  if (type.startsWith('reservation_')) {
    match = RegExp(r'^Your reservation for (.+) is now (.+)\.$')
        .firstMatch(body);
    if (match != null) {
      return l10n.notificationReservationStatus(
        match.group(1)!,
        localizedStatus(context, match.group(2)!),
      );
    }
  }
  return body;
}
