class RegistrationFormField {
  const RegistrationFormField({
    required this.id,
    required this.formVersionId,
    required this.label,
    required this.fieldType,
    required this.answerScope,
    required this.isRequired,
    this.optionsJson = const [],
    this.allowedMimeTypes = const [],
    this.maxFileCount,
    this.helpText,
    this.placeholder,
  });

  final String id;
  final String formVersionId;
  final String label;
  final String fieldType;
  final String answerScope;
  final bool isRequired;
  final List<dynamic> optionsJson;
  final List<String> allowedMimeTypes;
  final int? maxFileCount;
  final String? helpText;
  final String? placeholder;

  factory RegistrationFormField.fromJson(Map<String, dynamic> json) =>
      RegistrationFormField(
        id: json['id'] as String,
        formVersionId: json['form_version_id'] as String,
        label: json['label'] as String,
        fieldType: json['field_type'] as String,
        answerScope: json['answer_scope'] as String,
        isRequired: json['is_required'] as bool,
        optionsJson: json['options_json'] is List
            ? List<dynamic>.from(json['options_json'] as List)
            : const [],
        allowedMimeTypes: List<String>.from(
          json['allowed_mime_types'] as List<dynamic>? ?? const [],
        ),
        maxFileCount: (json['max_file_count'] as num?)?.toInt(),
        helpText: json['help_text'] as String?,
        placeholder: json['placeholder'] as String?,
      );
}

class RegistrationForm {
  const RegistrationForm({
    required this.id,
    required this.tripId,
    required this.title,
    required this.fields,
    this.instructions,
  });

  final String id;
  final String tripId;
  final String title;
  final String? instructions;
  final List<RegistrationFormField> fields;

  factory RegistrationForm.fromJson(Map<String, dynamic> json) =>
      RegistrationForm(
        id: json['id'] as String,
        tripId: json['trip_id'] as String,
        title: json['title'] as String,
        instructions: json['instructions'] as String?,
        fields: (json['fields'] as List<dynamic>? ?? const [])
            .map(
              (item) =>
                  RegistrationFormField.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
      );
}
