import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/ui_translation.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/registration_models.dart';
import '../../providers/api_providers.dart';
import '../companions/participant_draft.dart';
import '../profile/traveler_contact_fields.dart'
    show displayAlgerianPhone, normalizedAlgerianPhone;

String? normalizedFormPhone(String raw) {
  final value = raw.trim().replaceAll(RegExp(r'[ ()-]'), '');
  return normalizedAlgerianPhone(value) ??
      (RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(value) ? value : null);
}

String? formPhoneAnswer(String raw) {
  final normalized = normalizedFormPhone(raw);
  return normalized == null ? null : displayAlgerianPhone(normalized);
}

String? validateAnswer(
  RegistrationFormField field,
  dynamic value,
  List<String> files,
) {
  final empty =
      value == null || value == '' || (value is List && value.isEmpty);
  if (field.isRequired && (field.fieldType == 'file' ? files.isEmpty : empty)) {
    return '${field.label} is required.';
  }
  if (field.fieldType == 'file') {
    return files.length > (field.maxFileCount ?? 1) ? 'Too many files.' : null;
  }
  if (empty) return null;
  final text = value.toString();
  if (field.fieldType == 'email' &&
      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
    return 'Enter a valid email address.';
  }
  final phone = field.fieldType == 'phone' ? formPhoneAnswer(text) : null;
  if (field.fieldType == 'phone' && phone == null) {
    return 'Enter a valid Algerian phone number';
  }
  if (field.fieldType == 'number') {
    final number = num.tryParse(text);
    if (number == null || !number.isFinite) return 'Enter a valid number.';
    final minimum = field.validationJson['min'];
    final maximum = field.validationJson['max'];
    if (minimum is num && number < minimum) return 'Minimum: $minimum';
    if (maximum is num && number > maximum) return 'Maximum: $maximum';
  }
  if (field.fieldType == 'date' &&
      (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text) ||
          DateTime.tryParse(text) == null)) {
    return 'Use a valid date in YYYY-MM-DD format.';
  }
  final minLength = field.validationJson['min_length'];
  final maxLength = field.validationJson['max_length'];
  final length = (phone ?? text).length;
  if (minLength is num && length < minLength) {
    return 'Enter at least $minLength characters.';
  }
  if (maxLength is num && length > maxLength) {
    return 'Enter at most $maxLength characters.';
  }
  final allowed = field.optionValues;
  if (field.fieldType == 'single_choice' && !allowed.contains(value)) {
    return 'Choose an available option.';
  }
  if (field.fieldType == 'multiple_choice' &&
      (value is! List || value.any((v) => !allowed.contains(v)))) {
    return 'Choose available options.';
  }
  return null;
}

List<Map<String, dynamic>> answerPayload(
  List<RegistrationFormField> fields,
  ParticipantDraft draft,
) => [
  for (final field in fields.where((f) => f.isActive))
    if (draft.answers[field.id] != null ||
        (draft.fileIdsByField[field.id]?.isNotEmpty ?? false))
      {
        'field_id': field.id,
        'value': field.fieldType == 'file' ? null : draft.answers[field.id],
        'file_ids': List<String>.of(draft.fileIdsByField[field.id] ?? const []),
      },
];

class DynamicAnswers extends ConsumerStatefulWidget {
  const DynamicAnswers({
    super.key,
    required this.tripId,
    required this.fields,
    required this.draft,
  });
  final String tripId;
  final List<RegistrationFormField> fields;
  final ParticipantDraft draft;
  @override
  ConsumerState<DynamicAnswers> createState() => _DynamicAnswersState();
}

class _DynamicAnswersState extends ConsumerState<DynamicAnswers> {
  final Map<String, List<String>> names = {};
  bool uploading = false;
  String? error;

  Future<void> upload(RegistrationFormField field) async {
    try {
      final files = await FilePicker.pickFiles();
      if (!mounted || files.isEmpty) return;
      final ids = widget.draft.fileIdsByField.putIfAbsent(field.id, () => []);
      if (ids.length + files.length > (field.maxFileCount ?? 1)) {
        setState(
          () => error =
              'This question allows at most ${field.maxFileCount ?? 1} file(s).',
        );
        return;
      }
      setState(() {
        uploading = true;
        error = null;
      });
      for (final file in files) {
        final size = await file.length();
        final mime = switch (file.extension?.toLowerCase()) {
          'pdf' => 'application/pdf',
          'jpg' || 'jpeg' => 'image/jpeg',
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => '',
        };
        if (mime.isEmpty ||
            (field.allowedMimeTypes.isNotEmpty &&
                !field.allowedMimeTypes.contains(mime))) {
          throw const FormatException('Choose a permitted PDF or image file.');
        }
        final maxSize = field.validationJson['max_size_bytes'];
        if (size == 0 || size > 10 * 1024 * 1024) {
          throw const FormatException(
            'Choose a non-empty file of at most 10 MB.',
          );
        }
        if (maxSize is num && size > maxSize) {
          throw const FormatException(
            'This file exceeds the question size limit.',
          );
        }
        final bytes = await file.readAsBytes();
        if (!mounted) return;
        final result = await ref
            .read(filesRepositoryProvider)
            .uploadReservationFile(
              filename: file.name,
              mimeType: mime,
              bytes: bytes,
              idempotencyKey: const Uuid().v4(),
              tripId: widget.tripId,
              fieldId: field.id,
            );
        ids.add(result.fileId);
        names.putIfAbsent(field.id, () => []).add(file.name);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FormatException
              ? e.message.toString()
              : 'Upload failed. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final field in widget.fields.where((f) => f.isActive))
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _field(field),
        ),
      if (uploading) const LinearProgressIndicator(),
      if (error != null)
        LocalizedText(
          error!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      FormField<bool>(
        validator: (_) => uploading ? 'Wait for uploads to finish.' : null,
        builder: (state) => state.hasError
            ? LocalizedText(
                state.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              )
            : const SizedBox.shrink(),
      ),
    ],
  );

  Widget _field(RegistrationFormField field) {
    final label = '${field.label}${field.isRequired ? ' *' : ''}';
    String? validate(dynamic value) {
      final error = validateAnswer(
        field,
        value,
        widget.draft.fileIdsByField[field.id] ?? const [],
      );
      return error == null ? null : translateVisibleUi(context, error);
    }

    final value = widget.draft.answers[field.id];
    if (field.fieldType == 'file') {
      final ids = widget.draft.fileIdsByField[field.id] ?? const <String>[];
      return FormField<List<String>>(
        validator: (_) => validate(null),
        builder: (state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LocalizedText(label),
            if (field.helpText != null)
              LocalizedText(field.helpText!, translate: false),
            OutlinedButton.icon(
              onPressed: uploading || ids.length >= (field.maxFileCount ?? 1)
                  ? null
                  : () => upload(field),
              icon: const Icon(Icons.upload_file),
              label: const LocalizedText('Choose file'),
            ),
            for (var i = 0; i < ids.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: LocalizedText(
                  i < (names[field.id]?.length ?? 0)
                      ? names[field.id]![i]
                      : 'Uploaded attachment ${i + 1}',
                ),
                trailing: IconButton(
                  tooltip: translateUi(context, 'Remove file'),
                  icon: const Icon(Icons.close),
                  onPressed: uploading
                      ? null
                      : () => setState(() {
                          ids.removeAt(i);
                          if (i < (names[field.id]?.length ?? 0)) {
                            names[field.id]!.removeAt(i);
                          }
                        }),
                ),
              ),
            if (state.hasError)
              LocalizedText(
                state.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      );
    }
    final decoration = InputDecoration(
      labelText: label,
      helperText: field.helpText,
      hintText: field.placeholder,
    );
    if (field.fieldType == 'single_choice') {
      return DropdownButtonFormField<String>(
        initialValue: value as String?,
        decoration: decoration,
        validator: validate,
        items: [
          for (var i = 0; i < field.optionValues.length; i++)
            DropdownMenuItem(
              value: field.optionValues[i],
              child: LocalizedText(field.optionLabels[i], translate: false),
            ),
        ],
        onChanged: (v) => widget.draft.answers[field.id] = v,
      );
    }
    if (field.fieldType == 'multiple_choice') {
      return FormField<List<String>>(
        initialValue: value is List ? List<String>.from(value) : [],
        validator: validate,
        builder: (state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LocalizedText(label),
            if (field.helpText != null)
              LocalizedText(field.helpText!, translate: false),
            for (var i = 0; i < field.optionValues.length; i++)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: LocalizedText(field.optionLabels[i], translate: false),
                value: state.value!.contains(field.optionValues[i]),
                onChanged: (checked) {
                  final next = List<String>.of(state.value!);
                  checked == true
                      ? next.add(field.optionValues[i])
                      : next.remove(field.optionValues[i]);
                  state.didChange(next);
                  widget.draft.answers[field.id] = next;
                },
              ),
            if (state.hasError)
              LocalizedText(
                state.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      );
    }
    return TextFormField(
      initialValue: field.fieldType == 'phone'
          ? displayAlgerianPhone(value?.toString())
          : value?.toString(),
      decoration: decoration,
      validator: validate,
      maxLines: field.fieldType == 'textarea' ? 4 : 1,
      keyboardType: switch (field.fieldType) {
        'number' => const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        'phone' => TextInputType.phone,
        'email' => TextInputType.emailAddress,
        'date' => TextInputType.datetime,
        _ => TextInputType.text,
      },
      onChanged: (v) =>
          widget.draft.answers[field.id] = field.fieldType == 'number'
          ? num.tryParse(v.trim()) ?? v.trim()
          : field.fieldType == 'phone'
          ? formPhoneAnswer(v) ?? v.trim()
          : v.trim(),
    );
  }
}
