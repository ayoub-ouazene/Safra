import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';

class AgencyUploadTile extends StatelessWidget {
  const AgencyUploadTile({
    required this.onPick,
    this.filename,
    this.progress,
    this.enabled = true,
    super.key,
  });

  final VoidCallback onPick;
  final String? filename;
  final double? progress;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: SafraShapes.cardRadius,
        side: SafraShapes.border,
      ),
      child: InkWell(
        onTap: enabled ? onPick : null,
        borderRadius: SafraShapes.cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(SafraSpacing.lg),
          child: Row(
            children: [
              const Icon(
                Icons.image_outlined,
                color: SafraColors.primary,
                size: 32,
              ),
              const SizedBox(width: SafraSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      filename ?? 'Choose a cover image',
                      style: SafraTypography.cardTitle,
                    ),
                    const SizedBox(height: SafraSpacing.xs),
                    Text(
                      'JPEG, PNG or WEBP · up to 10 MB',
                      style: SafraTypography.secondary,
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: SafraSpacing.sm),
                      LinearProgressIndicator(value: progress),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: SafraSpacing.sm),
              const Icon(Icons.chevron_right, color: SafraColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class AgencyMediaPreview extends StatelessWidget {
  const AgencyMediaPreview({
    required this.bytes,
    required this.filename,
    super.key,
  });

  final Uint8List bytes;
  final String filename;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: SafraShapes.cardRadius,
          child: Image.memory(
            bytes,
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: SafraSpacing.sm),
        Text(filename, style: SafraTypography.secondary),
      ],
    );
  }
}

class AgencyFormFieldEditor extends StatelessWidget {
  const AgencyFormFieldEditor({
    required this.field,
    required this.onChanged,
    super.key,
  });

  final AgencyFormFieldDraftState field;
  final ValueChanged<AgencyFormFieldDraftState> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: SafraShapes.cardRadius,
        side: SafraShapes.border,
      ),
      child: Padding(
        padding: const EdgeInsets.all(SafraSpacing.lg),
        child: Column(
          children: [
            TextFormField(
              initialValue: field.label,
              decoration: const InputDecoration(labelText: 'Question label'),
              onChanged: (value) => onChanged(field.copyWith(label: value)),
            ),
            const SizedBox(height: SafraSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: field.fieldType,
              decoration: const InputDecoration(labelText: 'Field type'),
              items:
                  const [
                        'text',
                        'textarea',
                        'number',
                        'phone',
                        'email',
                        'date',
                        'single_choice',
                        'multiple_choice',
                        'file',
                      ]
                      .map(
                        (type) =>
                            DropdownMenuItem(value: type, child: Text(type)),
                      )
                      .toList(),
              onChanged: (value) {
                if (value != null) onChanged(field.copyWith(fieldType: value));
              },
            ),
            const SizedBox(height: SafraSpacing.md),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: field.answerScope,
                    decoration: const InputDecoration(labelText: 'Applies to'),
                    items: const [
                      DropdownMenuItem(
                        value: 'participant',
                        child: Text('Each participant'),
                      ),
                      DropdownMenuItem(
                        value: 'booking',
                        child: Text('Booking'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        onChanged(field.copyWith(answerScope: value));
                      }
                    },
                  ),
                ),
                const SizedBox(width: SafraSpacing.sm),
                Expanded(
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Required'),
                    value: field.required,
                    onChanged: (value) =>
                        onChanged(field.copyWith(required: value)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AgencyFormFieldDraftState {
  const AgencyFormFieldDraftState({
    required this.label,
    required this.fieldType,
    required this.answerScope,
    required this.required,
  });

  final String label;
  final String fieldType;
  final String answerScope;
  final bool required;

  AgencyFormFieldDraftState copyWith({
    String? label,
    String? fieldType,
    String? answerScope,
    bool? required,
  }) => AgencyFormFieldDraftState(
    label: label ?? this.label,
    fieldType: fieldType ?? this.fieldType,
    answerScope: answerScope ?? this.answerScope,
    required: required ?? this.required,
  );
}
