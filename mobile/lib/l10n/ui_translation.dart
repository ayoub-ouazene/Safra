import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'translation_lookup.dart';

String localizedStatus(BuildContext context, String status) {
  final normalized = status.replaceAll('_', ' ').trim().toLowerCase();
  if (normalized.isEmpty) return status;
  final l10n = AppLocalizations.of(context);
  if (l10n != null) {
    if (normalized == 'cancelled by traveler') {
      return l10n.statusCancelledByTraveler;
    }
    if (normalized == 'cancelled by agency') {
      return l10n.statusCancelledByAgency;
    }
    if (normalized == 'waiting list') {
      return translateUi(context, 'Waitlisted');
    }
  }
  final titled = normalized[0].toUpperCase() + normalized.substring(1);
  final translated = translateUi(context, titled);
  return translated == titled ? translateUi(context, normalized) : translated;
}

/// Resolves interpolated UI copy after static messages have been checked.
/// Backend-authored content has no matching pattern and stays as authored.
String translateVisibleUi(BuildContext context, String source) {
  final staticText = translateUi(context, source);
  if (staticText != source) return staticText;
  final l10n = AppLocalizations.of(context);
  if (l10n == null || l10n.localeName == 'en') return source;

  const statuses = {
    'pending',
    'pending review',
    'confirmed',
    'approved',
    'published',
    'verified',
    'unverified',
    'rejected',
    'cancelled',
    'waitlisted',
    'cancellation requested',
    'cancellation approved',
    'cancelled by traveler',
    'cancelled by agency',
    'waiting list',
  };
  if (statuses.contains(source.replaceAll('_', ' ').toLowerCase())) {
    return localizedStatus(context, source);
  }

  RegExpMatch? match;
  int number(int group) => int.parse(match!.group(group)!);
  String value(int group) => match!.group(group)!;

  match = RegExp(r'^(\d+) trips$').firstMatch(source);
  if (match != null) return l10n.tripCount(number(1));
  match = RegExp(r'^(\d+) days$').firstMatch(source);
  if (match != null) return l10n.dayCount(number(1));
  match = RegExp(r'^(\d+) travelers$').firstMatch(source);
  if (match != null) return l10n.travelerCount(number(1));
  match = RegExp(r'^(\d+) participants$').firstMatch(source);
  if (match != null) return l10n.participantCount(number(1));
  match = RegExp(r'^(\d+) (?:spots|spot\(s\))$').firstMatch(source);
  if (match != null) return l10n.spotCount(number(1));
  match = RegExp(r'^(\d+) places$').firstMatch(source);
  if (match != null) return l10n.placeCount(number(1));
  match = RegExp(r'^(\d+) places left$').firstMatch(source);
  if (match != null) return l10n.placeAvailable(number(1));
  match = RegExp(r'^(\d+) of (\d+) (?:places )?available$').firstMatch(source);
  if (match != null) return l10n.availablePlaces(number(1), number(2));
  match = RegExp(r'^([\d.,]+) DZD / traveler$').firstMatch(source);
  if (match != null) return l10n.pricePerTraveler(value(1));
  match = RegExp(r'^([\d.,]+) DZD / person$').firstMatch(source);
  if (match != null) return l10n.pricePerPerson(value(1));
  match = RegExp(r'^([\d.,]+) DZD per traveler$').firstMatch(source);
  if (match != null) return l10n.pricePerTravelerLong(value(1));
  match = RegExp(r'^Companion (\d+)$').firstMatch(source);
  if (match != null) return l10n.companionNumber(number(1));
  match = RegExp(r'^Good morning, (.+)$').firstMatch(source);
  if (match != null) return l10n.goodMorningName(value(1));
  match = RegExp(r'^(\d+) Requests$').firstMatch(source);
  if (match != null) return l10n.requestCount(number(1));
  match = RegExp(r'^(\d+) Confirmed Travelers$').firstMatch(source);
  if (match != null) return l10n.confirmedTravelerCount(number(1));
  match = RegExp(r'^(\d+) attachment\(s\) submitted$').firstMatch(source);
  if (match != null) return l10n.attachmentCount(number(1));
  match = RegExp(r'^Reference: (.+)$').firstMatch(source);
  if (match != null) return l10n.reservationReference(value(1));
  match = RegExp(r'^Booking reference: (.+)$').firstMatch(source);
  if (match != null) return l10n.bookingReference(value(1));
  match = RegExp(r'^Status: (.+)$').firstMatch(source);
  if (match != null) {
    return l10n.reservationStatus(localizedStatus(context, value(1)));
  }
  match = RegExp(r'^Agency status: (.+)$').firstMatch(source);
  if (match != null) {
    return l10n.agencyStatus(localizedStatus(context, value(1)));
  }
  match = RegExp(r'^(.+) to (.+) · (\d+) days$').firstMatch(source);
  if (match != null) return l10n.departureRoute(value(1), value(2), number(3));
  match = RegExp(r'^(.+)\n(.+) to (.+) · (\d+) days$').firstMatch(source);
  if (match != null) {
    return '${value(1)}\n${l10n.departureRoute(value(2), value(3), number(4))}';
  }
  match = RegExp(r'^([\d.,]+) DZD · (\d+) participant\(s\)$')
      .firstMatch(source);
  if (match != null) {
    return '${value(1)} ${l10n.localeName == 'ar' ? 'دج' : 'DZD'} · ${l10n.participantCount(number(2))}';
  }
  match = RegExp(r'^Meeting point: (.+)$').firstMatch(source);
  if (match != null) return l10n.meetingPoint(value(1));
  match = RegExp(r'^Agency: (.+)$').firstMatch(source);
  if (match != null) return l10n.agencyNameLabel(value(1));
  match = RegExp(r'^Destination: (.+)$').firstMatch(source);
  if (match != null) return l10n.destinationLabel(value(1));
  match = RegExp(r'^Starts: (.+)$').firstMatch(source);
  if (match != null) return l10n.startsLabel(value(1));
  match = RegExp(r'^Ends: (.+)$').firstMatch(source);
  if (match != null) return l10n.endsLabel(value(1));
  match = RegExp(r'^Duration: (\d+) days$').firstMatch(source);
  if (match != null) return l10n.durationLabel(number(1));
  match = RegExp(r'^Price per traveler: ([\d.,]+) DZD$').firstMatch(source);
  if (match != null) return l10n.pricePerTravelerLabel(value(1));
  match = RegExp(r'^(.+) is required\.$').firstMatch(source);
  if (match != null) return l10n.fieldRequired(value(1));
  match = RegExp(r'^Minimum: (.+)$').firstMatch(source);
  if (match != null) return l10n.minimumValue(value(1));
  match = RegExp(r'^Maximum: (.+)$').firstMatch(source);
  if (match != null) return l10n.maximumValue(value(1));
  match = RegExp(r'^Enter at least (\d+) characters\.$').firstMatch(source);
  if (match != null) return l10n.minimumLength(number(1));
  match = RegExp(r'^Enter at most (\d+) characters\.$').firstMatch(source);
  if (match != null) return l10n.maximumLength(number(1));
  match = RegExp(r'^This question allows at most (\d+) file\(s\)\.$')
      .firstMatch(source);
  if (match != null) return l10n.fileLimit(number(1));
  match = RegExp(r'^Uploaded attachment (\d+)$').firstMatch(source);
  if (match != null) return l10n.uploadedAttachment(number(1));
  match = RegExp(r'^Enter (.+)$').firstMatch(source);
  if (match != null) return l10n.enterField(translateUi(context, value(1)));
  match = RegExp(r'^Select (.+)$').firstMatch(source);
  if (match != null) return l10n.selectField(translateUi(context, value(1)));
  match = RegExp(r'^Submitted (.+)$').firstMatch(source);
  if (match != null) return l10n.submittedOn(value(1));
  match = RegExp(r'^Departure in (\d+) days and (\d+) hours$')
      .firstMatch(source);
  if (match != null) return l10n.departureCountdown(number(1), number(2));
  match = RegExp(
    r'^Your request for (\d+) participants? has been sent to the agency for manual review\.$',
  ).firstMatch(source);
  if (match != null) return l10n.requestSentCount(number(1));
  match = RegExp(r'^Approve request \((\d+) spots\)$').firstMatch(source);
  if (match != null) return l10n.requestApprovalSpots(number(1));
  match = RegExp(r'^Reserve (\d+) seat\(s\) for (.+)\?$').firstMatch(source);
  if (match != null) return l10n.reserveSeats(number(1), value(2));
  match = RegExp(r'^(\d+) spot\(s\) · Waiting queue$').firstMatch(source);
  if (match != null) return l10n.waitQueueSpots(number(1));
  match = RegExp(r'^View your (.+) reservation$').firstMatch(source);
  if (match != null) {
    return l10n.reservationWithStatus(localizedStatus(context, value(1)));
  }
  match = RegExp(
    r'^Up to (\d+) travelers, including you\. Each companion answers the same participant questions\.$',
  ).firstMatch(source);
  if (match != null) return l10n.upToTravelers(number(1));
  match = RegExp(r'^Published trip prices: (.+) to (.+) DZD$')
      .firstMatch(source);
  if (match != null) return l10n.tripPriceRange(value(1), value(2));
  match = RegExp(r'^Up to (\d+) participants per request$').firstMatch(source);
  if (match != null) return l10n.upToParticipantsPerRequest(number(1));
  match = RegExp(r'^(\d+)/(\d+) confirmed$').firstMatch(source);
  if (match != null) return l10n.confirmedCapacity(number(1), number(2));
  match = RegExp(r'^Participant (\d+)$').firstMatch(source);
  if (match != null) return l10n.participantNumber(number(1));
  match = RegExp(r'^(.+) · Participant (\d+)$').firstMatch(source);
  if (match != null) {
    return '${value(1)} · ${l10n.participantNumber(number(2))}';
  }
  match = RegExp(r'^(.+) · Primary traveler$').firstMatch(source);
  if (match != null) {
    return '${value(1)} · ${translateUi(context, 'Primary traveler')}';
  }
  match = RegExp(r'^Cancel (.+) and release (\d+) reserved seat\(s\)\?$')
      .firstMatch(source);
  if (match != null) return l10n.cancelReservedSeats(value(1), number(2));
  return source;
}
