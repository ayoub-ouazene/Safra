import 'package:flutter/widgets.dart';

import '../../core/network/api_client.dart';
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

String googleRegistrationErrorText(BuildContext context, ApiException error) {
  final strings = context.l10n;
  return switch (error.code) {
    'REQUEST_VALIDATION_FAILED' => strings.registrationInvalidFields,
    'ACCOUNT_ALREADY_EXISTS' => strings.registrationDuplicate,
    'ACCOUNT_SUSPENDED' => strings.registrationAccountInactive,
    'GOOGLE_ALREADY_REGISTERED' => strings.uiGoogleAlreadyRegistered,
    'GOOGLE_AUTH_UNAVAILABLE' => strings.uiGoogleUnavailable,
    'GOOGLE_LINK_CONFLICT' => strings.uiGoogleLinkConflict,
    'GOOGLE_LINK_REQUIRED' => strings.uiSignInWithYourSafraPasswordToLinkGoogle,
    'GOOGLE_LINK_UNAVAILABLE' => strings.uiGoogleLinkUnavailable,
    'GOOGLE_MAILBOX_VERIFICATION_REQUIRED' =>
      strings.googleMailboxVerificationRequired,
    'INVALID_GOOGLE_TOKEN' => strings.uiChooseGoogleAgain,
    _ => strings.uiGoogleSignInCouldNotBeCompleted,
  };
}

void scrollToRegistrationError(GlobalKey key) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final target = key.currentContext;
    if (target != null) Scrollable.ensureVisible(target);
  });
}
