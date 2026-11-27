import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../companions/participants_page.dart';

class RegistrationFormPage extends StatefulWidget {
  const RegistrationFormPage({super.key});

  @override
  State<RegistrationFormPage> createState() => _RegistrationFormPageState();
}

class _RegistrationFormPageState extends State<RegistrationFormPage> {
  bool accepted = false;

  @override
  Widget build(BuildContext context) {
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
          const TextField(
            decoration: InputDecoration(hintText: 'Amina Benali'),
          ),
          const SizedBox(height: 12),
          const _FieldLabel('Phone number'),
          const TextField(
            decoration: InputDecoration(hintText: '+213 555 12 34 56'),
          ),
          const SizedBox(height: 12),
          const _FieldLabel('National ID Document Copy *'),
          const TextField(
            decoration: InputDecoration(hintText: 'Upload a clear copy'),
          ),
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
                    MaterialPageRoute(builder: (_) => const ParticipantsPage()),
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
