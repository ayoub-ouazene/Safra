import 'package:flutter/material.dart';

import '../../l10n/translation_lookup.dart';

enum RegistrationContactQuestion {
  primaryName('Primary participant full name *'),
  primaryPhone('Phone number', keyboardType: TextInputType.phone),
  companionName('Full name *');

  const RegistrationContactQuestion(this.label, {this.keyboardType});

  final String label;
  final TextInputType? keyboardType;

  InputDecoration decoration(BuildContext context) =>
      InputDecoration(labelText: translateUi(context, label));
}
