import 'package:flutter/material.dart';

import '../../data/models/registration_models.dart';
import '../../l10n/localized_text.dart';

/// Renders a custom answer control without owning an answer, file or field ID.
class RegistrationQuestionControl extends StatelessWidget {
  const RegistrationQuestionControl({
    super.key,
    required this.label,
    required this.fieldType,
    required this.isRequired,
    this.helpText,
    this.placeholder,
    this.options = const [],
    this.value,
    this.validator,
    this.onChanged,
    this.onChooseFile,
    this.attachments = const [],
  });

  final String label;
  final String fieldType;
  final bool isRequired;
  final String? helpText;
  final String? placeholder;
  final List<dynamic> options;
  final dynamic value;
  final String? Function(dynamic)? validator;
  final ValueChanged<dynamic>? onChanged;
  final VoidCallback? onChooseFile;
  final List<Widget> attachments;

  @override
  Widget build(BuildContext context) {
    final caption = '$label${isRequired ? ' *' : ''}';
    final decoration = InputDecoration(
      labelText: caption,
      helperText: helpText,
      hintText: placeholder,
    );

    switch (fieldType) {
      case 'file':
        return FormField<List<String>>(
          validator: validator,
          builder: (state) => _labeledControl(state, caption, [
            OutlinedButton.icon(
              onPressed: onChooseFile,
              icon: const Icon(Icons.upload_file),
              label: const LocalizedText('Choose file'),
            ),
            ...attachments,
          ]),
        );
      case 'single_choice':
        return DropdownButtonFormField<String>(
          initialValue: value as String?,
          decoration: decoration,
          validator: validator,
          items: [
            for (final option in options)
              DropdownMenuItem(
                value: RegistrationFormField.optionValue(option),
                child: LocalizedText(
                  RegistrationFormField.optionLabel(option),
                  translate: false,
                ),
              ),
          ],
          onChanged: onChanged,
        );
      case 'multiple_choice':
        return FormField<List<String>>(
          initialValue: value is List ? List<String>.from(value as List) : [],
          validator: validator,
          builder: (state) => _labeledControl(state, caption, [
            for (final option in options)
              _checkbox(
                state,
                RegistrationFormField.optionValue(option),
                RegistrationFormField.optionLabel(option),
              ),
          ]),
        );
      default:
        return TextFormField(
          initialValue: value?.toString(),
          decoration: decoration,
          validator: validator,
          maxLines: fieldType == 'textarea' ? 4 : 1,
          keyboardType: switch (fieldType) {
            'number' => const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            'phone' => TextInputType.phone,
            'email' => TextInputType.emailAddress,
            'date' => TextInputType.datetime,
            _ => TextInputType.text,
          },
          enabled: onChanged != null,
          onChanged: onChanged,
        );
    }
  }

  Widget _checkbox(
    FormFieldState<List<String>> state,
    String value,
    String label,
  ) {
    final change = onChanged;
    return Material(
      type: MaterialType.transparency,
      child: CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: LocalizedText(label, translate: false),
        value: state.value!.contains(value),
        onChanged: change == null
            ? null
            : (checked) {
                final next = List<String>.of(state.value!);
                if (checked == true) {
                  next.add(value);
                } else {
                  next.remove(value);
                }
                state.didChange(next);
                change(next);
              },
      ),
    );
  }

  Widget _labeledControl(
    FormFieldState<List<String>> state,
    String caption,
    List<Widget> controls,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LocalizedText(caption),
      if (helpText != null) LocalizedText(helpText!, translate: false),
      ...controls,
      if (state.hasError)
        LocalizedText(
          state.errorText!,
          style: TextStyle(color: Theme.of(state.context).colorScheme.error),
        ),
    ],
  );
}
