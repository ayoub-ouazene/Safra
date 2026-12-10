import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

import '../agency/agency_catalog_cubit.dart';

bool hasNameLetter(String value) =>
    RegExp(r'\p{L}', unicode: true).hasMatch(value);

String? normalizedAlgerianPhone(String raw) {
  var value = raw.trim().replaceAll(RegExp(r'[ ()-]'), '');
  if (value.startsWith('00213')) {
    value = '+${value.substring(2)}';
  } else if (value.startsWith('0')) {
    value = '+213${value.substring(1)}';
  }
  return RegExp(r'^\+213(?:[1-4][0-9]{7}|[5-79][0-9]{8})$').hasMatch(value)
      ? value
      : null;
}

String displayAlgerianPhone(String? value) {
  final phone = value?.trim() ?? '';
  return phone.startsWith('+213') ? '0${phone.substring(4)}' : phone;
}

String calendarDate(DateTime date) => date.toIso8601String().split('T').first;

class TravelerContactFields extends StatelessWidget {
  const TravelerContactFields({
    super.key,
    required this.phone,
    required this.birthDate,
    required this.wilaya,
    required this.onDate,
    required this.onWilaya,
    this.requiredFields = true,
    this.requirePhone = false,
    this.enabled = true,
  });
  final TextEditingController phone;
  final DateTime? birthDate;
  final String? wilaya;
  final ValueChanged<DateTime> onDate;
  final ValueChanged<String?> onWilaya;
  final bool requiredFields;
  final bool requirePhone;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: phone,
          enabled: enabled,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          decoration: InputDecoration(
            labelText: translateUi(context, 'Phone number'),
            hintText: translateUi(context, '0555 12 34 56'),
          ),
          validator: (v) =>
              !requiredFields && !requirePhone && (v ?? '').trim().isEmpty
              ? null
              : normalizedAlgerianPhone(v ?? '') == null
              ? translateUi(context, 'Enter a valid Algerian phone number')
              : null,
        ),
        const SizedBox(height: 16),
        FormField<DateTime>(
          initialValue: birthDate,
          validator: (d) => requiredFields && d == null
              ? translateUi(context, 'Choose your date of birth')
              : null,
          builder: (field) => InkWell(
            onTap: !enabled
                ? null
                : () async {
                    final now = DateTime.now().toUtc().add(
                      const Duration(hours: 1),
                    );
                    final today = DateTime(now.year, now.month, now.day);
                    final date = await showDatePicker(
                      context: context,
                      initialDate: birthDate ?? today,
                      firstDate: DateTime(1),
                      lastDate: today,
                      currentDate: today,
                    );
                    if (date == null || !field.mounted) return;
                    field.didChange(date);
                    onDate(date);
                  },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: translateUi(context, 'Date of birth'),
                errorText: field.errorText,
                suffixIcon: const Icon(Icons.calendar_today_outlined),
              ),
              child: LocalizedText(
                birthDate == null
                    ? 'Choose date'
                    : MaterialLocalizations.of(context)
                          .formatMediumDate(birthDate!),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        BlocBuilder<AgencyCatalogCubit, AgencyCatalogState>(
          builder: (context, catalog) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: catalog.status == AgencyCatalogStatus.loaded
                    ? wilaya
                    : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: translateUi(context, 'Wilaya of residence'),
                ),
                items: [
                  for (final w in catalog.wilayas)
                    DropdownMenuItem(
                      value: w.code,
                      child: LocalizedText(
                        '${w.code} - ${w.localizedLabel(context)}',
                      ),
                    ),
                ],
                validator: (_) => requiredFields && wilaya == null
                    ? translateUi(context, 'Choose your wilaya')
                    : null,
                onChanged:
                    enabled && catalog.status == AgencyCatalogStatus.loaded
                    ? onWilaya
                    : null,
              ),
              if (catalog.status == AgencyCatalogStatus.loading)
                const LinearProgressIndicator(),
              if (catalog.status == AgencyCatalogStatus.failed)
                TextButton(
                  onPressed: () => context.read<AgencyCatalogCubit>().load(),
                  child: const LocalizedText('Retry loading wilayas'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
