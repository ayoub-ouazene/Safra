import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'l10n.dart';
import 'translation_lookup.dart';
import 'ui_translation.dart';
import '../features/reminders/reminder_notifications.dart';

/// Localizes the system notification templates emitted by the backend.
/// Agency announcements and free-text reasons remain as written.
String localizedNotificationTitle(
  BuildContext context,
  String type,
  String title, {
  Map<String, dynamic> data = const {},
}) {
  if (type == 'contextual_reminder') {
    return reminderNotificationText(
          data,
          Localizations.localeOf(context).languageCode,
          'title',
        ) ??
        title;
  }
  if (type == 'trip_discovery') return context.l10n.reminderDiscoveryTitle;
  if (type == 'trip_announcement' || type.isEmpty) return title;
  if (type == 'trip_updated') {
    return context.l10n.publishedTripNotificationTitle;
  }
  if (type == 'trip_memories') {
    return AppLocalizations.of(context)?.memoriesTitle ?? title;
  }
  if (type == 'agency_plan_expired') {
    return AppLocalizations.of(context)?.billingExpiredNotificationTitle ??
        title;
  }
  return translateUi(context, title);
}

String localizedNotificationBody(
  BuildContext context,
  String type,
  String body, {
  Map<String, dynamic> data = const {},
}) {
  final l10n = AppLocalizations.of(context);
  if (l10n == null) return body;
  if (type == 'contextual_reminder') {
    return reminderNotificationText(
          data,
          Localizations.localeOf(context).languageCode,
          'body',
        ) ??
        body;
  }
  if (type == 'trip_discovery') return l10n.reminderDiscoveryBody;
  if (data['trip_title'] case final String title when type == 'trip_updated') {
    final rawFields = data['changed_fields'];
    final fields = rawFields is List
        ? rawFields
              .whereType<String>()
              .map(l10n.publishedTripField)
              .whereType<String>()
              .toSet()
        : <String>{};
    return fields.isEmpty
        ? l10n.publishedTripNotificationGeneric(title)
        : l10n.publishedTripNotificationBody(
            title,
            fields.join(l10n.localeName == 'ar' ? '، ' : ', '),
          );
  }
  if (type == 'trip_memories') {
    final match = RegExp(r'^(.+) shared photos from (.+)\.$').firstMatch(body);
    if (match != null && l10n.localeName != 'en') {
      return l10n.memoriesNotificationBody(match.group(1)!, match.group(2)!);
    }
  }
  if (type == 'agency_plan_expired') {
    return l10n.billingExpiredNotificationBody;
  }
  if (type == 'reservation_submitted') {
    final legacy = RegExp(r'^([A-Z0-9]+) was submitted for (.+)\.$')
        .firstMatch(body);
    if (legacy != null) {
      return '${l10n.uiReservationRequest}: ${legacy.group(2)!}';
    }
  }
  if (l10n.localeName == 'en') return body;
  RegExpMatch? match;
  final reasonIndex = body.indexOf(' Reason: ');
  final core = reasonIndex < 0 ? body : body.substring(0, reasonIndex);
  final reason = reasonIndex < 0 ? null : body.substring(reasonIndex + 9);
  String withReason(String text) =>
      reason == null ? text : '$text ${l10n.notificationReason(reason)}';

  if (type == 'trip_cancelled') {
    match = RegExp(r"^(.+) cancelled the trip '(.+)'\.$").firstMatch(core);
    if (match != null) {
      return l10n.notificationTripCancelledByAgency(
        match.group(1)!,
        match.group(2)!,
      );
    }
  }
  if (type == 'reservation_submitted') {
    match = RegExp(r'^(.+) requested a place on (.+)\.$').firstMatch(core);
    if (match != null) {
      return l10n.notificationTravelerRequest(match.group(1)!, match.group(2)!);
    }
  }
  if (type == 'reservation_cancellation_requested') {
    match = RegExp(r'^(.+) requested to cancel a reservation for (.+)\.$')
        .firstMatch(core);
    if (match != null) {
      return withReason(
        l10n.notificationTravelerCancellationRequest(
          match.group(1)!,
          match.group(2)!,
        ),
      );
    }
  }
  if (type.startsWith('reservation_')) {
    for (final (action, translate)
        in <(String, String Function(String, String))>[
          ('confirmed', l10n.notificationAgencyConfirmed),
          ('declined', l10n.notificationAgencyDeclined),
          ('waitlisted', l10n.notificationAgencyWaitlisted),
          (
            'approved cancellation of',
            l10n.notificationAgencyCancellationApproved,
          ),
        ]) {
      match = RegExp(
        '^(.+) ${RegExp.escape(action)} your reservation for (.+)\\.\$',
      ).firstMatch(core);
      if (match != null) {
        return withReason(translate(match.group(1)!, match.group(2)!));
      }
    }
  }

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
