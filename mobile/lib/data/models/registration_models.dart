class RegistrationFormField {
  const RegistrationFormField({
    required this.id,
    required this.formVersionId,
    required this.label,
    required this.fieldType,
    required this.answerScope,
    required this.isRequired,
    this.isActive = true,
    this.optionsJson = const [],
    this.allowedMimeTypes = const [],
    this.maxFileCount,
    this.helpText,
    this.placeholder,
    this.validationJson = const {},
  });

  final String id;
  final String formVersionId;
  final String label;
  final String fieldType;
  final String answerScope;
  final bool isRequired;
  final bool isActive;
  final List<dynamic> optionsJson;
  final List<String> allowedMimeTypes;
  final int? maxFileCount;
  final String? helpText;
  final String? placeholder;
  final Map<String, dynamic> validationJson;

  List<String> get optionValues => optionsJson.map((v) => v is Map ? (v['value'] ?? v['label']).toString() : v.toString()).toList();
  List<String> get optionLabels => optionsJson.map((v) => v is Map ? (v['label'] ?? v['value']).toString() : v.toString()).toList();

  factory RegistrationFormField.fromJson(Map<String, dynamic> json) =>
      RegistrationFormField(
        id: json['id'] as String,
        formVersionId: json['form_version_id'] as String,
        label: json['label'] as String,
        fieldType: json['field_type'] as String,
        answerScope: json['answer_scope'] as String,
        isRequired: json['is_required'] as bool,
        isActive: json['is_active'] as bool? ?? true,
        optionsJson: json['options_json'] is List
            ? List<dynamic>.from(json['options_json'] as List)
            : List<dynamic>.from(
                (json['options_json'] as Map?)?['options'] ?? const [],
              ),
        allowedMimeTypes: List<String>.from(
          json['allowed_mime_types'] as List<dynamic>? ?? const [],
        ),
        maxFileCount: (json['max_file_count'] as num?)?.toInt(),
        helpText: json['help_text'] as String?,
        placeholder: json['placeholder'] as String?,
        validationJson: Map<String, dynamic>.from(json['validation_json'] as Map? ?? const {}),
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
