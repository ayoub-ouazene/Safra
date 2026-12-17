import 'package:flutter/widgets.dart';

import '../../core/network/api_client.dart';
import '../../l10n/l10n.dart';
import '../../l10n/translation_lookup.dart';
import 'pending_registration_controller.dart';

String registrationIssueText(BuildContext context, RegistrationIssue issue) {
  final strings = context.l10n;
  return switch (issue) {
    RegistrationIssue.offline => strings.registrationOffline,
    RegistrationIssue.unavailable => strings.registrationUnavailable,
    RegistrationIssue.storage => strings.registrationStorageIssue,
    RegistrationIssue.invalidCode => strings.registrationInvalidCode,
    RegistrationIssue.missing => strings.registrationNotFound,
    RegistrationIssue.changed => strings.registrationChallengeChanged,
    RegistrationIssue.ended => strings.registrationExpired,
    RegistrationIssue.duplicate => strings.registrationDuplicate,
    RegistrationIssue.invalidEmail => strings.registrationInvalidEmail,
    RegistrationIssue.invalidFields => strings.registrationInvalidFields,
    RegistrationIssue.rateLimited => strings.registrationRateLimited,
    RegistrationIssue.cooldown => strings.registrationCooldown,
    RegistrationIssue.exhausted => strings.registrationExhausted,
  };
}

String googleRegistrationErrorText(BuildContext context, ApiException error) {
  final strings = context.l10n;
  if (error.code == 'GOOGLE_MAILBOX_VERIFICATION_REQUIRED') {
    return strings.googleMailboxVerificationRequired;
  }
  if (error.code != 'REQUEST_VALIDATION_FAILED') {
    return translateUi(context, error.message);
  }

  const labels = {
    'first_name': 'First name',
    'last_name': 'Last name',
    'phone_e164': 'Phone number',
    'date_of_birth': 'Date of birth',
    'home_wilaya_code': 'Wilaya of residence',
    'agency_name': 'Agency name',
    'contact_phone_e164': 'Contact phone',
    'wilaya_code': 'Wilaya',
    'city': 'City',
    'address_text': 'Address',
    'description': 'Agency description',
    'website_url': 'Website',
  };
  final details = error.details;
  if (details is! List) return strings.registrationInvalidFields;
  final fields = <String>{};
  for (final detail in details.whereType<Map>()) {
    final location = detail['location'];
    if (location is! List || location.isEmpty) continue;
    final label = labels[location.last];
    if (label != null) fields.add(translateUi(context, label));
  }
  return [
    strings.registrationInvalidFields,
    if (fields.isNotEmpty) fields.join(' · '),
  ].join('\n');
}
