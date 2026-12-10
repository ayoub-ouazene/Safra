import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/widgets/offline_banner.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/widgets/feedback/async_state_widgets.dart';

import '../../data/models/profile_models.dart';
import '../../core/widgets/traveler_bottom_bar.dart';

import 'package:go_router/go_router.dart';

import 'traveler_contact_fields.dart';
import '../agency/agency_catalog_cubit.dart';
import '../../core/widgets/profile_logout_button.dart';
import '../../core/widgets/language_setting_tile.dart';
import '../../core/widgets/push_setting_tile.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/translation_lookup.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import 'profile_cubit.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().load();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ProfileCubit, ProfileState>(
    builder: (context, profileState) {
      final identity = profileState.identity;
      final person = profileState.travelerProfile;
      final loading =
          profileState.status == ProfileStatus.initial ||
          profileState.status == ProfileStatus.loading;
      final failed = profileState.status == ProfileStatus.loadFailed;
      final wilayas = context.watch<AgencyCatalogCubit>().state.wilayas;
      return Scaffold(
        appBar: const SafraPageAppBar(title: _Copy.title, showBack: false),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (loading)
                    const SafraSurfaceCard(
                      child: SizedBox(
                        height: 220,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: CircleAvatar(
                            backgroundColor: SafraColors.sage,
                          ),
                        ),
                      ),
                    )
                  else if (failed || person == null || identity == null)
                    profileState.error is OfflineCacheMiss
                        ? SafraOfflineEmptyCard(
                            onRetry: () => context.read<ProfileCubit>().load(),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const LocalizedText(_Copy.loadError),
                              TextButton(
                                onPressed: () =>
                                    context.read<ProfileCubit>().load(),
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
                            identity.email,
                            style: SafraTypography.secondary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/traveler/profile/edit'),
                      icon: const Icon(Icons.edit_outlined),
                      label: const LocalizedText(_Copy.edit),
                    ),
                    const SizedBox(height: 16),
                    SafraSurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (label, value) in [
                            (
                              'Phone number',
                              displayAlgerianPhone(person.phone),
                            ),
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
                                      .where(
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
                  if (!loading) ...[
                    const SizedBox(height: 24),
                    const LocalizedText(
                      _Copy.settings,
                      style: SafraTypography.sectionHeading,
                    ),
                    const LanguageSettingTile(),
                    const PushSettingTile(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.help_outline),
                      title: const LocalizedText(_Copy.help),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const _HelpPage(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const ProfileLogoutButton(),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class TravelerEditProfilePage extends StatefulWidget {
  const TravelerEditProfilePage({super.key});

  @override
  State<TravelerEditProfilePage> createState() => _TravelerEditProfileState();
}

class _TravelerEditProfileState extends State<TravelerEditProfilePage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _birthDate;
  String? _wilaya;

  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().load();
  }

  void _prefill(TravelerProfile person) {
    if (_initialized) return;
    _initialized = true;
    _name.text = person.fullName;
    _phone.text = displayAlgerianPhone(person.phone);
    _city.text = person.homeCity ?? '';
    _birthDate = person.birthDate;
    _wilaya = person.homeWilayaCode;
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await context.read<ProfileCubit>().updateTravelerProfile(
      fullName: _name.text.trim(),
      homeCity: _city.text.trim(),
      phone: normalizedAlgerianPhone(_phone.text),
      dateOfBirth: _birthDate == null ? null : calendarDate(_birthDate!),
      homeWilayaCode: _wilaya,
    );
  }

  void _returnToProfile() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/traveler?tab=3');
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ProfileCubit, ProfileState>(
    listener: (context, state) {
      if (state.status == ProfileStatus.saved) {
        _returnToProfile();
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.success('Profile updated'));
      } else if (state.status == ProfileStatus.saveFailed) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(_saveError(state.error)));
      }
    },
    builder: (context, profileState) => PopScope(
      canPop: !profileState.isSaving,
      child: Scaffold(
        appBar: SafraPageAppBar(
          title: 'Edit profile',
          onBack: () {
            if (!profileState.isSaving) _returnToProfile();
          },
        ),
        bottomNavigationBar: TravelerBottomBar(
          selectedIndex: 3,
          onDestinationSelected: (index) {
            if (profileState.isSaving) return;
            if (index == 3) {
              _returnToProfile();
            } else {
              context.go('/traveler?tab=$index');
            }
          },
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (profileState.status == ProfileStatus.initial ||
                      profileState.status == ProfileStatus.loading)
                    const Center(child: CircularProgressIndicator())
                  else if (profileState.status == ProfileStatus.loadFailed ||
                      profileState.travelerProfile == null)
                    SafraErrorCard(
                      message: profileState.error is OfflineCacheMiss
                          ? OfflineCacheMiss.message
                          : _Copy.loadError,
                      onRetry: () => context.read<ProfileCubit>().load(),
                    )
                  else
                    Builder(
                      builder: (context) {
                        final person = profileState.travelerProfile!;
                        _prefill(person);
                        return Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _name,
                                enabled: !profileState.isSaving,
                                maxLength: 160,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: translateUi(
                                    context,
                                    _Copy.fullName,
                                  ),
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
                                enabled: !profileState.isSaving,
                                requiredFields: false,
                                requirePhone: person.phone != null,
                                onDate: (d) => setState(() => _birthDate = d),
                                onWilaya: (w) => setState(() => _wilaya = w),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _city,
                                enabled: !profileState.isSaving,
                                maxLength: 120,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: translateUi(context, _Copy.city),
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: profileState.isSaving
                                    ? null
                                    : _returnToProfile,
                                child: const LocalizedText(_Copy.cancel),
                              ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: profileState.isSaving ? null : _save,
                                child: LocalizedText(
                                  profileState.isSaving
                                      ? _Copy.saving
                                      : _Copy.save,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

String _saveError(Object? failure) {
  if (failure is ApiException) return failure.message;
  if (failure is DioException) {
    final data = failure.response?.data;
    final problem = data is Map ? data['error'] : null;
    if (problem is Map && problem['message'] is String) {
      return problem['message'] as String;
    }
  }
  return _Copy.saveError;
}

class _HelpPage extends StatelessWidget {
  const _HelpPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const SafraPageAppBar(title: _Copy.help),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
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
  static const help = 'How Safra works';
  static const helpBody =
      'Safra connects travelers with domestic trip organizers in Algeria.\n\nReservation requests are reviewed manually by the agency. Pending requests do not hold seats.\n\nConfirmed travelers can read one-way trip announcements. There is no participant chat.\n\nSafra does not process trip payments or refunds in the app.\n\nProfile changes require a connection. Push notifications can be enabled in device settings.';
  static const saveError =
      'Profile was not saved. Check your connection and try again.';
}
