import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/widgets/offline_banner.dart';

import 'package:flutter/material.dart';

import '../../core/widgets/feedback/async_state_widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/profile_models.dart';
import '../../core/widgets/traveler_bottom_bar.dart';

import 'package:go_router/go_router.dart';

import 'traveler_contact_fields.dart';
import 'profile_photo_editor.dart';
import '../../core/widgets/profile_logout_button.dart';
import '../../core/widgets/language_setting_tile.dart';
import '../../core/widgets/push_setting_tile.dart';
import '../../core/widgets/safra_guide_tile.dart';
import '../reminders/reminder_settings_page.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';
import '../../l10n/translation_lookup.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../providers/api_providers.dart';
import '../../providers/profile_providers.dart';

final localNotificationPreferenceProvider = StateProvider<bool>((ref) => true);

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(identityProvider);
    final profile = ref.watch(travelerProfileProvider);
    final loading =
        (identity.isLoading && identity.valueOrNull == null) ||
        (profile.isLoading && profile.valueOrNull == null);
    final failed = identity.hasError || profile.hasError;
    final person = profile.valueOrNull;
    final wilayas = ref.watch(residenceWilayasProvider).valueOrNull;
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
                        child: CircleAvatar(backgroundColor: SafraColors.sage),
                      ),
                    ),
                  )
                else if (failed ||
                    person == null ||
                    identity.valueOrNull == null)
                  identity.error is OfflineCacheMiss ||
                          profile.error is OfflineCacheMiss
                      ? SafraOfflineEmptyCard(
                          onRetry: () {
                            ref.invalidate(identityProvider);
                            ref.invalidate(travelerProfileProvider);
                          },
                        )
                      : Column(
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
                  Material(
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: Ink(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: [Color(0xff0b504a), SafraColors.primary],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 20, 18, 6),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                ProfilePhotoEditor(
                                  agency: false,
                                  radius: 32,
                                  assetId: person.avatarAssetId,
                                  fallback: const Icon(
                                    Icons.person_outline,
                                    color: SafraColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      LocalizedText(
                                        person.fullName,
                                        translate: false,
                                        style: SafraTypography.sectionHeading
                                            .copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      SelectableText(
                                        identity.value!.email,
                                        textDirection: TextDirection.ltr,
                                        style: SafraTypography.secondary
                                            .copyWith(color: SafraColors.sage),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Divider(color: Color(0x40ffffff)),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: () =>
                                  context.push('/traveler/profile/edit'),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const LocalizedText(_Copy.edit),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SafraSurfaceCard(
                    onTap: () => context.push('/traveler/profile/history'),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.travel_explore,
                          color: SafraColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.tripHistoryTitle,
                                style: SafraTypography.cardTitle,
                              ),
                              Text(
                                context.l10n.tripHistoryProfileHint,
                                style: SafraTypography.secondary,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward,
                          size: 19,
                          color: SafraColors.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SafraSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (icon, label, value) in [
                          (
                            Icons.phone_outlined,
                            'Phone number',
                            displayAlgerianPhone(person.phone),
                          ),
                          (
                            Icons.cake_outlined,
                            'Date of birth',
                            person.birthDate == null
                                ? null
                                : MaterialLocalizations.of(context)
                                      .formatMediumDate(person.birthDate!),
                          ),
                          (
                            Icons.place_outlined,
                            'Wilaya of residence',
                            wilayas
                                    ?.where(
                                      (w) => w.code == person.homeWilayaCode,
                                    )
                                    .firstOrNull
                                    ?.label ??
                                person.homeWilayaCode,
                          ),
                          (
                            Icons.location_city_outlined,
                            'Home city',
                            person.homeCity,
                          ),
                        ])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Icon(
                                  icon,
                                  color: SafraColors.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      LocalizedText(
                                        label,
                                        style: SafraTypography.caption,
                                      ),
                                      const SizedBox(height: 3),
                                      SelectableText(
                                        value?.isNotEmpty == true
                                            ? value!
                                            : translateUi(
                                                context,
                                                'Not provided',
                                              ),
                                        style: SafraTypography.body.copyWith(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
                  const ReminderSettingsTile(),
                  const SafraGuideTile(),
                  const SizedBox(height: 24),
                  const ProfileLogoutButton(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TravelerEditProfilePage extends ConsumerStatefulWidget {
  const TravelerEditProfilePage({super.key});

  @override
  ConsumerState<TravelerEditProfilePage> createState() =>
      _TravelerEditProfileState();
}

class _TravelerEditProfileState extends ConsumerState<TravelerEditProfilePage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _city = TextEditingController();
  bool _saving = false;
  final _phone = TextEditingController();
  DateTime? _birthDate;
  String? _wilaya;

  bool _initialized = false;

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
      _returnToProfile();
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Profile updated'));
    } on DioException catch (failure) {
      final data = failure.response?.data;
      final problem = data is Map ? data['error'] : null;
      _error(
        problem is Map && problem['message'] is String
            ? problem['message'] as String
            : _Copy.saveError,
      );
    } on ApiException catch (failure) {
      _error(failure.message);
    } catch (_) {
      _error(_Copy.saveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _returnToProfile() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/traveler?tab=3');
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: SafraPageAppBar(
        title: 'Edit profile',
        onBack: () {
          if (!_saving) _returnToProfile();
        },
      ),
      bottomNavigationBar: TravelerBottomBar(
        selectedIndex: 3,
        onDestinationSelected: (index) {
          if (_saving) return;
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
                ref
                    .watch(travelerProfileProvider)
                    .when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) => SafraErrorCard(
                        message: error is OfflineCacheMiss
                            ? OfflineCacheMiss.message
                            : _Copy.loadError,
                        onRetry: () => ref.invalidate(travelerProfileProvider),
                      ),
                      data: (person) {
                        _prefill(person);
                        return Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _name,
                                enabled: !_saving,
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
                              OutlinedButton(
                                onPressed: _saving ? null : _returnToProfile,
                                child: const LocalizedText(_Copy.cancel),
                              ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: _saving ? null : _save,
                                child: LocalizedText(
                                  _saving ? _Copy.saving : _Copy.save,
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
  static const saveError =
      'Profile was not saved. Check your connection and try again.';
}
