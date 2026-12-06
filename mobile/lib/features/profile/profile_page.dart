import '../../l10n/localized_text.dart';
import '../../l10n/translation_lookup.dart';

import 'package:flutter/material.dart';

import '../../core/widgets/feedback/async_state_widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'traveler_contact_fields.dart';
import '../../core/widgets/profile_logout_button.dart';
import '../../core/widgets/language_setting_tile.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../providers/api_providers.dart';
import '../../providers/profile_providers.dart';

final localNotificationPreferenceProvider = StateProvider<bool>((ref) => true);

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _city = TextEditingController();
  bool _editing = false;
  bool _saving = false;
  final _phone = TextEditingController();
  DateTime? _birthDate;
  String? _wilaya;

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _error(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SafraFeedback.error(message));
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateTravelerProfile(
            fullName: _name.text.trim(),
            homeCity: _city.text.trim(),
            phone: normalizedAlgerianPhone(_phone.text),
            dateOfBirth: _birthDate == null ? null : calendarDate(_birthDate!),
            homeWilayaCode: _wilaya,
          );
      if (!mounted) return;
      ref.invalidate(travelerProfileProvider);
      setState(() => _editing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Profile updated'));
    } catch (_) {
      _error(_Copy.saveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final identity = ref.watch(identityProvider);
    final profile = ref.watch(travelerProfileProvider);
    final loading = identity.isLoading || profile.isLoading;
    final failed = identity.hasError || profile.hasError;
    final person = profile.valueOrNull;
    final wilayas = ref.watch(residenceWilayasProvider).valueOrNull;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SafraPageHeader(title: _Copy.title),
                const SizedBox(height: 24),
                if (loading)
                  SizedBox(
                    height: (MediaQuery.sizeOf(context).height * .55).clamp(
                      240.0,
                      560.0,
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  )
                else if (failed ||
                    person == null ||
                    identity.valueOrNull == null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LocalizedText(_Copy.loadError),
                      TextButton(
                        onPressed: () {
                          ref.invalidate(identityProvider);
                          ref.invalidate(travelerProfileProvider);
                        },
                        child: const LocalizedText(_Copy.retry),
                      ),
                    ],
                  )
                else ...[
                  SafraSurfaceCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          backgroundColor: SafraColors.sage,
                          child: Icon(
                            Icons.person_outline,
                            color: SafraColors.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        LocalizedText(
                          person.fullName,
                          translate: false,
                          style: SafraTypography.pageTitle,
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          identity.value!.email,
                          style: SafraTypography.secondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_editing)
                    Form(
                      key: _form,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _name,
                            enabled: !_saving,
                            maxLength: 160,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: translateUi(context, _Copy.fullName),
                            ),
                            validator: (value) =>
                                value == null || !hasNameLetter(value)
                                ? translateUi(context, _Copy.nameRequired)
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TravelerContactFields(
                            phone: _phone,
                            birthDate: _birthDate,
                            wilaya: _wilaya,
                            enabled: !_saving,
                            requiredFields: false,
                            requirePhone: person.phone != null,
                            onDate: (d) => setState(() => _birthDate = d),
                            onWilaya: (w) => setState(() => _wilaya = w),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _city,
                            enabled: !_saving,
                            maxLength: 120,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: translateUi(context, _Copy.city),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _saving
                                      ? null
                                      : () => setState(() => _editing = false),
                                  child: const LocalizedText(_Copy.cancel),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton(
                                  onPressed: _saving ? null : _save,
                                  child: LocalizedText(
                                    _saving ? _Copy.saving : _Copy.save,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else ...[
                    OutlinedButton.icon(
                      onPressed: () {
                        _name.text = person.fullName;
                        _city.text = person.homeCity ?? '';
                        _phone.text = person.phone ?? '';
                        _birthDate = person.birthDate;
                        _wilaya = person.homeWilayaCode;
                        setState(() => _editing = true);
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const LocalizedText(_Copy.edit),
                    ),
                    const SizedBox(height: 16),
                    SafraSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (label, value) in [
                            ('Phone number', person.phone),
                            (
                              'Date of birth',
                              person.birthDate == null
                                  ? null
                                  : MaterialLocalizations.of(context)
                                        .formatMediumDate(person.birthDate!),
                            ),
                            (
                              'Wilaya of residence',
                              wilayas
                                      ?.where(
                                        (w) => w.code == person.homeWilayaCode,
                                      )
                                      .firstOrNull
                                      ?.localizedLabel(context) ??
                                  person.homeWilayaCode,
                            ),
                            ('Home city', person.homeCity),
                          ])
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: LocalizedText(
                                label,
                                style: SafraTypography.caption,
                              ),
                              subtitle: SelectableText(
                                value?.isNotEmpty == true
                                    ? value!
                                    : translateUi(context, 'Not provided'),
                                style: SafraTypography.body,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 24),
                const LocalizedText(
                  _Copy.settings,
                  style: SafraTypography.sectionHeading,
                ),
                const LanguageSettingTile(),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const LocalizedText(_Copy.notifications),
                  subtitle: const LocalizedText(_Copy.localOnly),
                  value: ref.watch(localNotificationPreferenceProvider),
                  onChanged: (value) =>
                      ref
                              .read(
                                localNotificationPreferenceProvider.notifier,
                              )
                              .state =
                          value,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.help_outline),
                  title: const LocalizedText(_Copy.help),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const _HelpPage()),
                  ),
                ),
                const SizedBox(height: 24),
                ProfileLogoutButton(enabled: !_saving),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpPage extends StatelessWidget {
  const _HelpPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          SafraPageHeader(title: _Copy.help, showBack: true),
          SizedBox(height: 24),
          LocalizedText(_Copy.helpBody, style: SafraTypography.body),
        ],
      ),
    ),
  );
}

abstract final class _Copy {
  static const title = 'Traveler Profile';
  static const loadError =
      'Profile details are unavailable. Sign in or check your connection.';
  static const retry = 'Retry';
  static const fullName = 'Full name';
  static const city = 'Home city (optional)';
  static const nameRequired = 'Enter your full name.';
  static const cancel = 'Cancel';
  static const save = 'Save profile';
  static const saving = 'Saving…';
  static const edit = 'Change information';
  static const settings = 'Device settings';
  static const notifications = 'Notification preference';
  static const localOnly =
      'Local preference for this app session only. Does not enable push delivery or change your inbox.';
  static const help = 'How Safra works';
  static const helpBody =
      'Safra connects travelers with domestic trip organizers in Algeria.\n\nReservation requests are reviewed manually by the agency. Pending requests do not hold seats.\n\nConfirmed travelers can read one-way trip announcements. There is no participant chat.\n\nSafra does not process trip payments or refunds in the app.\n\nProfile changes require a connection. Push delivery is not configured in this version.';
  static const saveError =
      'Profile was not saved. Check your connection and try again.';
}
