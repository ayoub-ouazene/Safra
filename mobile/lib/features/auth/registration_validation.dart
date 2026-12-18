import 'package:flutter/widgets.dart';

import '../../core/network/api_client.dart';
import '../../l10n/l10n.dart';

const minimumTravelerRegistrationAge = 18;

final _emailLocalPart = RegExp(
  r"^(?:[a-zA-Z0-9!#$%&'*+/=?^_{}|~.-]|[\x60]|[^\x00-\x7f])+$",
);
final _emailUnsafeCharacters = RegExp(r'[\p{C}\p{Z}]', unicode: true);
final _emailDomainLabel = RegExp(
  r'^[\p{L}\p{M}\p{N}](?:[\p{L}\p{M}\p{N}-]*[\p{L}\p{M}\p{N}])?$',
  unicode: true,
);
final _emailDomainEnding = RegExp(r'[\p{L}\p{M}]$', unicode: true);

bool isRegistrationEmail(String raw) {
  final email = raw.trim();
  if (email.runes.length > 254 || _emailUnsafeCharacters.hasMatch(email)) {
    return false;
  }
  final parts = email.split('@');
  if (parts.length != 2) return false;
  final local = parts.first;
  final domain = parts.last;
  final labels = domain.split('.');
  return _emailLocalPart.hasMatch(local) &&
      !local.startsWith('.') &&
      !local.endsWith('.') &&
      !local.contains('..') &&
      labels.length >= 2 &&
      labels.every(_emailDomainLabel.hasMatch) &&
      _emailDomainEnding.hasMatch(domain);
}

String? registrationPasswordError(BuildContext context, String password) {
  final length = password.runes.length;
  if (length < 6) return context.l10n.uiUseAtLeast6Characters;
  if (length > 128) return context.l10n.uiUseAtMost128Characters;
  return null;
}

String? registrationConfirmationError(
  BuildContext context,
  String confirmation,
  String password,
) {
  if (confirmation.isEmpty) return context.l10n.registrationConfirmRequired;
  if (confirmation != password) return context.l10n.uiPasswordsMustMatch;
  return null;
}

enum RegistrationField {
  firstName('first_name'),
  lastName('last_name'),
  email('email'),
  phone('phone_e164'),
  birthDate('date_of_birth'),
  homeWilaya('home_wilaya_code'),
  password('password'),
  agencyName('agency_name'),
  contactPhone('contact_phone_e164'),
  agencyWilaya('wilaya_code'),
  city('city'),
  address('address_text'),
  description('description'),
  website('website_url');

  const RegistrationField(this.apiName);

  final String apiName;

  String errorText(BuildContext context, String type) {
    final strings = context.l10n;
    return switch (this) {
      firstName when type == 'string_too_long' =>
        strings.uiUseAtMost160CharactersForYour,
      firstName => strings.enterFirstName,
      lastName
          when type == 'string_too_long' ||
              type == 'registration_full_name_too_long' =>
        strings.uiUseAtMost160CharactersForYour,
      lastName => strings.enterLastName,
      email => strings.uiEnterAValidEmailAddress,
      phone || contactPhone => strings.uiEnterAValidAlgerianPhoneNumber,
      birthDate when type == 'missing' => strings.uiChooseYourDateOfBirth,
      birthDate when type == 'traveler_registration_minimum_age' =>
        strings.registrationTravelerMinimumAge,
      birthDate => strings.registrationBirthDateInvalid,
      homeWilaya || agencyWilaya => strings.uiChooseYourWilaya,
      password when type == 'string_too_long' =>
        strings.uiUseAtMost128Characters,
      password => strings.uiUseAtLeast6Characters,
      agencyName when type == 'string_too_long' =>
        strings.registrationAgencyNameTooLong,
      agencyName => strings.uiEnterYourAgencyName,
      city when type == 'string_too_long' => strings.registrationCityTooLong,
      city ||
      address ||
      description ||
      website => strings.registrationFieldInvalid,
    };
  }
}

final _fieldsByApiName = {
  for (final field in RegistrationField.values) field.apiName: field,
};

Map<RegistrationField, String> registrationFieldErrors(Object error) {
  if (error is! ApiException) return const {};
  if (error.code == 'REGISTRATION_EMAIL_INVALID') {
    return const {RegistrationField.email: 'value_error'};
  }
  final details = error.details;
  if (error.code != 'REQUEST_VALIDATION_FAILED' || details is! List) {
    return const {};
  }
  final fields = <RegistrationField, String>{};
  for (final detail in details.whereType<Map>()) {
    final location = detail['location'];
    final type = detail['type'];
    if (location is! List || location.length != 2 || location.first != 'body') {
      continue;
    }
    final field = _fieldsByApiName[location.last];
    if (field != null && type is String) fields[field] = type;
  }
  return fields;
}

bool validateRegistrationForm(FormState form) {
  FocusManager.instance.primaryFocus?.unfocus();
  final invalid = form.validateGranularly();
  if (invalid.isEmpty) return true;
  final first = invalid.first;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (first.mounted) Scrollable.ensureVisible(first.context);
  });
  return false;
}
