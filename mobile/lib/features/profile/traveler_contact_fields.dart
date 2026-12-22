import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../agency/agency_catalogs.dart';

final residenceWilayasProvider = FutureProvider((ref) => loadWilayas());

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

DateTime _algeriaToday(DateTime instant) {
  final now = instant.toUtc().add(const Duration(hours: 1));
  return DateTime(now.year, now.month, now.day);
}

class TravelerContactFields extends ConsumerWidget {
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
    this.birthDateEnabled = true,
    this.phoneError,
    this.birthDateError,
    this.wilayaError,
    this.onPhoneChanged,
    this.minimumAge,
    this.clock = DateTime.now,
  });
  final TextEditingController phone;
  final DateTime? birthDate;
  final String? wilaya;
  final ValueChanged<DateTime> onDate;
  final ValueChanged<String?> onWilaya;
  final bool requiredFields;
  final bool requirePhone;
  final bool enabled;
  final bool birthDateEnabled;
  final String? phoneError;
  final String? birthDateError;
  final String? wilayaError;
  final ValueChanged<String>? onPhoneChanged;
  final int? minimumAge;
  final DateTime Function() clock;

  DateTime _latestBirthDate(DateTime today) {
    final age = minimumAge;
    if (age == null) return today;
    final year = today.year - age;
    final lastDay = DateUtils.getDaysInMonth(year, today.month);
    // A cutoff on February 29 includes only February 28 in a non-leap birth year.
    return DateTime(
      year,
      today.month,
      today.day > lastDay ? lastDay : today.day,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(residenceWilayasProvider);
    final wilayas = catalog.valueOrNull ?? const <AgencyCatalogOption>[];
    final wilayaAvailable = wilayas.any((option) => option.code == wilaya);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: phone,
          onChanged: onPhoneChanged,
          enabled: enabled,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          autofillHints: const [AutofillHints.telephoneNumber],
          decoration: InputDecoration(
            errorMaxLines: 3,
            labelText: translateUi(context, 'Phone number'),
            hintText: translateUi(context, '0555 12 34 56'),
            errorText: phoneError,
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
          key: ValueKey(birthDate?.millisecondsSinceEpoch),
          initialValue: birthDate,
          validator: (date) {
            if (!requiredFields) return null;
            if (date == null) return context.l10n.uiChooseYourDateOfBirth;
            final today = _algeriaToday(clock());
            if (date.year < 1 || date.isAfter(today)) {
              return context.l10n.registrationBirthDateInvalid;
            }
            if (date.isAfter(_latestBirthDate(today))) {
              return context.l10n.registrationTravelerMinimumAge;
            }
            return null;
          },
          builder: (field) => InkWell(
            onTap: !enabled || !birthDateEnabled
                ? null
                : () async {
                    final today = _algeriaToday(clock());
                    final last = _latestBirthDate(today);
                    final first = DateTime(1);
                    final current = birthDate ?? last;
                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          current.isBefore(first) || current.isAfter(last)
                          ? last
                          : current,
                      firstDate: first,
                      lastDate: last,
                      currentDate: today,
                      errorInvalidText: minimumAge == null
                          ? null
                          : context.l10n.registrationTravelerMinimumAge,
                      builder: minimumAge == null
                          ? null
                          : (context, child) {
                              final theme = Theme.of(context);
                              return Theme(
                                data: theme.copyWith(
                                  inputDecorationTheme: theme
                                      .inputDecorationTheme
                                      .copyWith(errorMaxLines: 3),
                                ),
                                child: child!,
                              );
                            },
                    );
                    if (date == null || !field.mounted) return;
                    field.didChange(date);
                    onDate(date);
                  },
            child: InputDecorator(
              decoration: InputDecoration(
                errorMaxLines: 3,
                labelText: translateUi(context, 'Date of birth'),
                errorText: field.errorText ?? birthDateError,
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
        DropdownButtonFormField<String>(
          initialValue: wilayaAvailable ? wilaya : null,
          isExpanded: true,
          decoration: InputDecoration(
            errorMaxLines: 3,
            labelText: translateUi(context, 'Wilaya of residence'),
            errorText: wilayaError,
          ),
          items: [
            for (final w in wilayas)
              DropdownMenuItem(
                value: w.code,
                child: LocalizedText(
                  '${w.code} - ${w.localizedLabel(context)}',
                ),
              ),
          ],
          validator: (_) => requiredFields && !wilayaAvailable
              ? translateUi(context, 'Choose your wilaya')
              : null,
          onChanged: enabled && catalog.hasValue ? onWilaya : null,
        ),
        if (catalog.isLoading) const LinearProgressIndicator(),
        if (catalog.hasError)
          TextButton(
            onPressed: () => ref.invalidate(residenceWilayasProvider),
            child: const LocalizedText('Retry loading wilayas'),
          ),
      ],
    );
  }
}
