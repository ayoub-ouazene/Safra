import 'package:flutter/material.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/network/api_config.dart';
import '../../providers/api_providers.dart';

import '../../data/models/registration_models.dart';
import '../../providers/form_providers.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../companions/participants_page.dart';

class RegistrationFormPage extends StatelessWidget {
  const RegistrationFormPage({super.key, this.tripId});

  final String? tripId;

  @override
  Widget build(BuildContext context) =>
      ProviderScope(child: _RegistrationFormContent(tripId: tripId));
}

class _RegistrationFormContent extends ConsumerStatefulWidget {
  const _RegistrationFormContent({required this.tripId});

  final String? tripId;

  @override
  ConsumerState<_RegistrationFormContent> createState() =>
      _RegistrationFormPageState();
}

class _RegistrationFormPageState
    extends ConsumerState<_RegistrationFormContent> {
  final _nameController = TextEditingController(text: 'Amina Benali');
  final _phoneController = TextEditingController(text: '+213 555 12 34 56');
  bool accepted = false;
  String? uploadedFileName;
  String? uploadedFileId;
  bool uploading = false;
  String? uploadError;
  final Map<String, TextEditingController> _dynamicControllers = {};

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    for (final controller in _dynamicControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDocument() async {
    final result = await FilePicker.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    final file = result?.files.single;
    if (file == null || file.bytes == null) return;
    setState(() {
      uploading = true;
      uploadError = null;
    });
    try {
      if (ApiConfig.useApi && widget.tripId != null) {
        final completed = await ref
            .read(filesRepositoryProvider)
            .uploadReservationFile(
              filename: file.name,
              mimeType: _mimeType(file.extension),
              bytes: file.bytes!,
              idempotencyKey: const Uuid().v4(),
              tripId: widget.tripId,
            );
        uploadedFileId = completed.fileId;
      }
      setState(() => uploadedFileName = file.name);
    } catch (_) {
      setState(
        () => uploadError = 'Unable to upload this document. Please try again.',
      );
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  String _mimeType(String? extension) => switch (extension?.toLowerCase()) {
    'pdf' => 'application/pdf',
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    _ => 'image/webp',
  };

  Widget _buildDynamicField(RegistrationFormField field) {
    final controller = _dynamicControllers.putIfAbsent(
      field.id,
      () => TextEditingController(),
    );
    if (field.fieldType == 'single_choice' && field.optionsJson.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<String>(
          decoration: InputDecoration(labelText: field.label),
          items: field.optionsJson
              .map(
                (option) => DropdownMenuItem(
                  value: option.toString(),
                  child: Text(option.toString()),
                ),
              )
              .toList(),
          onChanged: (value) => controller.text = value ?? '',
          validator: field.isRequired
              ? (value) => value == null || value.isEmpty ? 'Required' : null
              : null,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: field.fieldType == 'phone'
            ? TextInputType.phone
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: field.label,
          hintText: field.placeholder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.tripId == null
        ? null
        : ref.watch(publicRegistrationFormProvider(widget.tripId!));
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Trip Registration', showBack: true),
          const SizedBox(height: 16),
          const SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Timimoun Red Oasis Trek',
                  style: SafraTypography.cardTitle,
                ),
                SizedBox(height: 4),
                Text(
                  '14–16 November 2026 · 18,500 DZD / person',
                  style: SafraTypography.secondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SafraSurfaceCard(
            color: SafraColors.sage,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Agency Instructions', style: SafraTypography.cardTitle),
                SizedBox(height: 6),
                Text(
                  'Use the same name and document details as your national ID. The agency reviews every request manually.',
                  style: SafraTypography.body,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Full name'),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(hintText: 'Amina Benali'),
          ),
          const SizedBox(height: 12),
          const _FieldLabel('Phone number'),
          TextField(
            controller: _phoneController,
            decoration: const InputDecoration(hintText: '+213 555 12 34 56'),
          ),
          const SizedBox(height: 12),
          const _FieldLabel('National ID Document Copy *'),
          TextField(
            readOnly: true,
            onTap: uploading ? null : _pickDocument,
            decoration: InputDecoration(
              hintText: uploadedFileName ?? 'Choose file to upload',
              prefixIcon: const Icon(Icons.attach_file),
              suffixIcon: uploading
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      onPressed: _pickDocument,
                      icon: const Icon(Icons.upload_outlined),
                      tooltip: 'Choose file',
                    ),
            ),
          ),
          if (uploadedFileId != null)
            const Text(
              'Document uploaded securely.',
              style: SafraTypography.caption,
            ),
          if (uploadError != null)
            Text(uploadError!, style: const TextStyle(color: Colors.red)),
          if (form?.hasValue == true && form!.value!.fields.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(form.value!.title, style: SafraTypography.sectionHeading),
            if (form.value!.instructions != null)
              Text(form.value!.instructions!, style: SafraTypography.secondary),
            const SizedBox(height: 12),
            ...form.value!.fields
                .where((field) => field.answerScope == 'booking')
                .map(_buildDynamicField),
          ],
          const SizedBox(height: 12),
          CheckboxListTile(
            value: accepted,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('I confirm these details are accurate'),
            onChanged: (value) => setState(() => accepted = value ?? false),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: accepted
                ? () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ParticipantsPage(
                        tripId: widget.tripId,
                        formVersionId: form?.value?.id,
                        primaryName: _nameController.text.trim(),
                        primaryPhone: _phoneController.text.trim(),
                        bookingAnswers: _dynamicControllers.map(
                          (fieldId, controller) =>
                              MapEntry(fieldId, controller.text),
                        ),
                        uploadedFileIds: [?uploadedFileId],
                      ),
                    ),
                  )
                : null,
            child: const Text('Continue to Participants'),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      label,
      style: SafraTypography.secondary.copyWith(fontWeight: FontWeight.w600),
    ),
  );
}
