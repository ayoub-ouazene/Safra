import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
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
