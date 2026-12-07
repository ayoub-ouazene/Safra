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
import '../../core/widgets/profile_logout_button.dart';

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
    final loading = identity.isLoading || profile.isLoading;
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
                  identity.error is OfflineCacheMiss ||
                          profile.error is OfflineCacheMiss
                      ? SafraOfflineEmptyCard(onRetry: () {
                          ref.invalidate(identityProvider);
                          ref.invalidate(travelerProfileProvider);
                        })
                      : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(_Copy.loadError),
                      TextButton(
                        onPressed: () {
                          ref.invalidate(identityProvider);
                          ref.invalidate(travelerProfileProvider);
                        },
                        child: const Text(_Copy.retry),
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
                        Text(person.fullName, style: SafraTypography.pageTitle),
                        const SizedBox(height: 8),
                        SelectableText(
                          identity.value!.email,
                          style: SafraTypography.secondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/traveler/profile/edit'),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text(_Copy.edit),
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
                                    ?.label ??
                                person.homeWilayaCode,
                          ),
                          ('Home city', person.homeCity),
                        ])
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(label, style: SafraTypography.caption),
                            subtitle: SelectableText(
                              value?.isNotEmpty == true
                                  ? value!
                                  : 'Not provided',
                              style: SafraTypography.body,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                const Text(
                  _Copy.settings,
                  style: SafraTypography.sectionHeading,
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(_Copy.notifications),
                  subtitle: const Text(_Copy.localOnly),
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
                  title: const Text(_Copy.help),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const _HelpPage()),
                  ),
                ),
                const SizedBox(height: 24),
                const ProfileLogoutButton(),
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
    _phone.text = person.phone ?? '';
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
                                decoration: const InputDecoration(
                                  labelText: _Copy.fullName,
                                ),
                                validator: (value) =>
                                    value == null || !hasNameLetter(value)
                                    ? _Copy.nameRequired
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
                                decoration: const InputDecoration(
                                  labelText: _Copy.city,
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _saving ? null : _returnToProfile,
                                child: const Text(_Copy.cancel),
                              ),
                              const SizedBox(height: 8),
                              FilledButton(
                                onPressed: _saving ? null : _save,
                                child: Text(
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
          Text(_Copy.helpBody, style: SafraTypography.body),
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
