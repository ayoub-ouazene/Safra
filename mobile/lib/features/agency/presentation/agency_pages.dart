import '../../../l10n/translation_lookup.dart';
import '../../../l10n/ui_translation.dart';
import '../../../l10n/formatters.dart';
import '../../../l10n/localized_text.dart';

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/widgets/profile_logout_button.dart';
import '../../../core/widgets/language_setting_tile.dart';
import '../../../core/widgets/push_setting_tile.dart';
import '../../../l10n/l10n.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_theme.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/feedback/async_state_widgets.dart';
import '../../../core/widgets/safra_status_badge.dart';
import '../../../core/widgets/last_synced_label.dart';
import '../../../providers/offline_cache_providers.dart';
import '../../../providers/trip_providers.dart';
import '../../../providers/api_providers.dart';
import '../../../app/startup_splash.dart';
import '../../notifications/notifications_page.dart';
import '../../profile/traveler_contact_fields.dart'
    show displayAlgerianPhone, normalizedAlgerianPhone;
import '../../../data/models/reservation_models.dart';
import '../agency_catalogs.dart';
import '../agency_models.dart';
import '../agency_provider.dart';
import 'agency_design.dart';
import 'agency_forms.dart';
import 'agency_widgets.dart';
import 'attachment_opener.dart';

class AgencyDashboardPage extends ConsumerWidget {
  const AgencyDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(agencyProfileProvider);
    final trips = ref.watch(agencyTripsProvider);
    final recentReservations = ref.watch(agencyRecentReservationsProvider);
    bool resolved(AsyncValue<dynamic> value) =>
        value.valueOrNull != null || !value.isLoading;
    if (resolved(profile) && resolved(trips) && resolved(recentReservations)) {
      markStartupContentReady(ref, context);
    }
    return Scaffold(
      appBar: const AgencyTopBar(title: 'Agency Portal', showBack: false),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 0),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(offlineCacheProvider).invalidateCollections([
            'agency_profile',
            'agency_trips',
            'agency_reservations',
          ], discardSaved: false);
          if (!context.mounted) return;
          ref.invalidate(agencyProfileProvider);
          ref.invalidate(agencyTripsProvider);
          try {
            await Future.wait([
              ref.read(agencyProfileProvider.future),
              ref.read(agencyTripsProvider.future),
            ]);
          } catch (_) {
            /* The watched providers display the error. */
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AgencyDesign.pagePadding.copyWith(bottom: 32),
          children: [
            profile.when(
              skipLoadingOnRefresh: true,
              skipLoadingOnReload: true,
              loading: () => LocalizedText(
                'Good morning',
                style: SafraTypography.pageTitle.copyWith(fontSize: 22),
              ),
              error: (_, _) => LocalizedText(
                'Good morning',
                style: SafraTypography.pageTitle.copyWith(fontSize: 22),
              ),
              data: (value) => LocalizedText(
                'Good morning, ${value.name}',
                style: SafraTypography.pageTitle.copyWith(fontSize: 22),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            LocalizedText(
              'Here is what is happening with your expeditions.',
              style: SafraTypography.secondary.copyWith(
                color: AgencyDesign.muted,
              ),
            ),
            const LastSyncedLabel(scope: CacheScopeKey('agency_trips', 'all')),
            const SizedBox(height: SafraSpacing.lg),
            profile.when(
              skipLoadingOnRefresh: true,
              skipLoadingOnReload: true,
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => SafraErrorCard(
                message: _message(error),
                onRetry: () => ref.invalidate(agencyProfileProvider),
              ),
              data: (value) => _ProfileSummary(profile: value),
            ),
            const SizedBox(height: SafraSpacing.section),
            _DashboardMetrics(
              trips: trips.valueOrNull,
              reservations: recentReservations.valueOrNull,
            ),
            const SizedBox(height: SafraSpacing.md),
            FilledButton.icon(
              onPressed: () => context.push('/agency/trips/new'),
              icon: const Icon(Icons.add),
              label: const LocalizedText('Create New Expedition'),
            ),
            const SizedBox(height: SafraSpacing.section),
            trips.when(
              skipLoadingOnRefresh: true,
              skipLoadingOnReload: true,
              loading: () => const _DashboardLoading(),
              error: (error, _) => SafraErrorCard(
                message: _message(error),
                onRetry: () => ref.invalidate(agencyTripsProvider),
              ),
              data: (items) => _DashboardTrips(trips: items),
            ),
            const SizedBox(height: SafraSpacing.section),
            AgencyCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: SafraColors.infoText,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LocalizedText(
                      'Keep your expedition information and registration forms up to date before publishing.',
                      style: SafraTypography.secondary.copyWith(
                        color: AgencyDesign.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SafraSpacing.section),
            recentReservations.when(
              skipLoadingOnRefresh: true,
              skipLoadingOnReload: true,
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => SafraErrorCard(
                message: _message(error),
                onRetry: () => ref.invalidate(agencyRecentReservationsProvider),
              ),
              data: (items) => _RecentReservations(reservations: items),
            ),
          ],
        ),
      ),
    );
  }
}

class AgencyTripsPage extends ConsumerStatefulWidget {
  const AgencyTripsPage({super.key});

  @override
  ConsumerState<AgencyTripsPage> createState() => _AgencyTripsPageState();
}

class _AgencyTripsPageState extends ConsumerState<AgencyTripsPage> {
  String _filter = 'all';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(agencyTripsProvider);
    return Scaffold(
      appBar: AgencyTopBar(
        title: 'My Expeditions',
        showBack: Navigator.canPop(context),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/agency/trips/new'),
        backgroundColor: AgencyDesign.primary,
        foregroundColor: SafraColors.surface,
        icon: const Icon(Icons.add),
        label: const LocalizedText('Create New Expedition'),
      ),
      body: trips.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () => ref.invalidate(agencyTripsProvider),
          ),
        ),
        data: (items) {
          final filtered = items.where((trip) {
            final matchesFilter = _filter == 'all' || trip.status == _filter;
            final matchesQuery =
                _query.trim().isEmpty ||
                trip.title.toLowerCase().contains(
                  _query.trim().toLowerCase(),
                ) ||
                trip.destinationCity.toLowerCase().contains(
                  _query.trim().toLowerCase(),
                );
            return matchesFilter && matchesQuery;
          }).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              SafraSpacing.screen,
              SafraSpacing.lg,
              SafraSpacing.screen,
              120,
            ),
            children: [
              LocalizedText(
                'Find and manage your expeditions',
                style: SafraTypography.secondary.copyWith(
                  color: AgencyDesign.muted,
                ),
              ),
              const SizedBox(height: SafraSpacing.sm),
              AgencySearchField(
                hintText: translateUi(context, 'Search trips'),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: SafraSpacing.md),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final filter in const [
                      'all',
                      'draft',
                      'published',
                      'completed',
                      'cancelled',
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: SafraSpacing.sm,
                        ),
                        child: ChoiceChip(
                          label: LocalizedText(
                            filter == 'all' ? 'All' : _titleCase(filter),
                          ),
                          selected: _filter == filter,
                          selectedColor: SafraColors.sage,
                          backgroundColor: SafraColors.surface,
                          side: const BorderSide(color: SafraColors.line),
                          labelStyle: TextStyle(
                            color: _filter == filter
                                ? SafraColors.successText
                                : SafraColors.muted,
                            fontSize: 12,
                            fontWeight: _filter == filter
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: SafraSpacing.lg),
              if (filtered.isEmpty)
                SafraEmptyCard(
                  message: items.isEmpty
                      ? 'No trips yet. Create your first trip.'
                      : 'No trips match your search.',
                  action: items.isEmpty
                      ? FilledButton.icon(
                          onPressed: () => context.push('/agency/trips/new'),
                          icon: const Icon(Icons.add),
                          label: const LocalizedText('Create trip'),
                        )
                      : null,
                )
              else
                for (final trip in filtered)
                  AgencyTripCard(
                    trip: trip,
                    onTap: () => context.push('/agency/trips/${trip.id}'),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class AgencyTripEditorPage extends ConsumerWidget {
  const AgencyTripEditorPage({this.tripId, super.key});

  final String? tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tripId != null) {
      final trip = ref.watch(agencyTripProvider(tripId!));
      return Scaffold(
        appBar: const AgencyTopBar(title: 'Edit trip'),
        bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
        body: trip.when(
          skipLoadingOnRefresh: true,
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Padding(
            padding: const EdgeInsets.all(SafraSpacing.screen),
            child: SafraErrorCard(message: _message(error)),
          ),
          data: (value) => _TripEditorBody(trip: value),
        ),
      );
    }
    return Scaffold(
      appBar: const AgencyTopBar(title: 'New Expedition (1/3)'),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: const _TripEditorBody(),
    );
  }
}

class _TripEditorBody extends ConsumerWidget {
  const _TripEditorBody({this.trip});

  final AgencyTrip? trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AgencyTripEditorForm(
      trip: trip,
      onSubmit: (data) async {
        final repository = ref.read(agencyRepositoryProvider);
        try {
          final saved = trip == null
              ? await repository.createTrip(data.toJson())
              : await repository.updateTrip(trip!.id, data.toJson());
          if (!context.mounted) return;
          ref.invalidate(agencyTripsProvider);
          context.go('/agency/trips/${saved.id}');
        } on ApiException catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SafraFeedback.error(error.message));
          }
        }
      },
    );
  }
}

class AgencyTripManagementPage extends ConsumerWidget {
  const AgencyTripManagementPage({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(agencyTripProvider(tripId));
    if (trip.valueOrNull != null || !trip.isLoading) {
      markStartupContentReady(ref, context, routePath: '/agency/trips/$tripId');
    }
    return Scaffold(
      appBar: const AgencyTopBar(title: 'Manage Expedition'),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: trip.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () => ref.invalidate(agencyTripProvider(tripId)),
          ),
        ),
        data: (value) => ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
            _ManagementSummary(trip: value),
            const SizedBox(height: SafraSpacing.section),
            AgencySectionHeading(title: 'Trip management'),
            const SizedBox(height: SafraSpacing.sm),
            AgencyCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  AgencyActionRow(
                    icon: Icons.fact_check_outlined,
                    title: 'Review participant requests',
                    subtitle: 'Review requests and make decisions',
                    onTap: () => context.push('/agency/trips/$tripId/requests'),
                  ),
                  AgencyActionRow(
                    icon: Icons.dynamic_form_outlined,
                    title: 'Registration Form Builder',
                    subtitle: 'Configure traveler questions',
                    onTap: () => context.push('/agency/trips/$tripId/form'),
                  ),
                  AgencyActionRow(
                    icon: Icons.campaign_outlined,
                    title: 'Broadcast Trip Announcement',
                    subtitle: 'Send an update to confirmed travelers',
                    onTap: () =>
                        context.push('/agency/trips/$tripId/announcements'),
                  ),
                  AgencyActionRow(
                    icon: Icons.edit_outlined,
                    title: 'Edit Trip Logistics & Inclusions',
                    subtitle: 'Update trip details',
                    onTap: () => context.push('/agency/trips/$tripId/edit'),
                  ),
                  AgencyActionRow(
                    icon: Icons.people_outline,
                    title: 'Participants roster',
                    subtitle: 'View confirmed travelers',
                    onTap: () =>
                        context.push('/agency/trips/$tripId/participants'),
                  ),
                  AgencyActionRow(
                    icon: Icons.hourglass_bottom,
                    title: 'Waiting List',
                    subtitle: 'View the FIFO waiting queue',
                    onTap: () =>
                        context.push('/agency/trips/$tripId/waiting-list'),
                  ),
                  AgencyActionRow(
                    icon: Icons.remove_red_eye_outlined,
                    title: 'Preview public listing',
                    subtitle: 'See what travelers will see',
                    onTap: () => context.push('/agency/trips/$tripId/media'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SafraSpacing.lg),
            if (value.status == 'draft')
              FilledButton.icon(
                onPressed: () => _publish(context, ref, value),
                icon: const Icon(Icons.publish),
                label: const LocalizedText('Publish trip'),
              )
            else if (value.status == 'published')
              OutlinedButton.icon(
                style: safraOutlineButtonStyle(foreground: SafraColors.error),
                onPressed: () => _cancel(context, ref, value),
                icon: const Icon(Icons.cancel_outlined),
                label: const LocalizedText('Cancel trip'),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _publish(
    BuildContext context,
    WidgetRef ref,
    AgencyTrip trip,
  ) async {
    try {
      final published = await ref
          .read(agencyRepositoryProvider)
          .publishTrip(trip.id);
      if (!context.mounted) return;
      ref.invalidate(agencyTripProvider(trip.id));
      ref.invalidate(agencyTripsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Trip published'));
      context.go('/agency/trips/${published.id}');
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
    }
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    AgencyTrip trip,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const LocalizedText('Cancel trip?'),
            content: const LocalizedText(
              'Confirmed travelers will be notified.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const LocalizedText('Keep trip'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: SafraColors.error,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const LocalizedText('Cancel trip'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    try {
      await ref.read(agencyRepositoryProvider).cancelTrip(trip.id);
      if (!context.mounted) return;
      ref.invalidate(agencyTripProvider(trip.id));
      ref.invalidate(agencyTripsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.status('Trip cancelled', 'cancelled'));
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
    }
  }
}

final _profileWilayasProvider = FutureProvider((ref) => loadWilayas());

class AgencyProfilePage extends ConsumerWidget {
  const AgencyProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(agencyProfileProvider);
    final wilayas = ref.watch(_profileWilayasProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: const AgencyTopBar(title: 'Agency profile', showBack: false),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 3),
      body: ListView(
        padding: const EdgeInsets.all(SafraSpacing.screen),
        children: [
          ...profile.when<List<Widget>>(
            skipLoadingOnRefresh: false,
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (error, _) => [
              SafraErrorCard(
                message: _message(error),
                onRetry: () => ref.invalidate(agencyProfileProvider),
              ),
            ],
            data: (agency) => [
              AgencyCard(child: _ProfileIdentity(profile: agency)),
              const SizedBox(height: SafraSpacing.lg),
              OutlinedButton.icon(
                onPressed: () => context.go('/agency/profile/edit'),
                icon: const Icon(Icons.edit_outlined),
                label: const LocalizedText('Edit profile'),
              ),
              const SizedBox(height: SafraSpacing.section),
              const LocalizedText(
                'Company details',
                style: SafraTypography.sectionHeading,
              ),
              const SizedBox(height: SafraSpacing.sm),
              AgencyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, (label, value)) in [
                      ('Contact email', agency.email),
                      (
                        'Wilaya',
                        wilayas
                                .where((w) => w.code == agency.wilayaCode)
                                .firstOrNull
                                ?.localizedLabel(context) ??
                            agency.wilayaCode,
                      ),
                      ('City', agency.city),
                      ('Address', agency.address),
                      ('Description', agency.description),
                      ('Website', agency.website),
                    ].indexed) ...[
                      if (index > 0) const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: SafraSpacing.sm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LocalizedText(
                              label,
                              style: SafraTypography.caption,
                            ),
                            const SizedBox(height: SafraSpacing.xs),
                            SelectableText(
                              value?.trim().isNotEmpty == true
                                  ? value!
                                  : translateUi(context, 'Not provided'),
                              style: SafraTypography.body.copyWith(
                                color: SafraColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SafraSpacing.section),
          LocalizedText(
            context.l10n.settings,
            style: SafraTypography.sectionHeading,
          ),
          const LanguageSettingTile(),
          const PushSettingTile(),
          const SizedBox(height: SafraSpacing.section),
          const ProfileLogoutButton(),
        ],
      ),
    );
  }
}

class AgencyEditProfilePage extends ConsumerStatefulWidget {
  const AgencyEditProfilePage({super.key});

  @override
  ConsumerState<AgencyEditProfilePage> createState() =>
      _AgencyEditProfilePageState();
}

class _AgencyEditProfilePageState extends ConsumerState<AgencyEditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _address;
  late final TextEditingController _description;
  late final TextEditingController _website;
  String? _wilaya;
  late AgencyProfile _original;
  bool _initialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _email = TextEditingController();
    _phone = TextEditingController();
    _city = TextEditingController();
    _address = TextEditingController();
    _description = TextEditingController();
    _website = TextEditingController();
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _email,
      _phone,
      _city,
      _address,
      _description,
      _website,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(agencyProfileProvider);
    final wilayas = ref.watch(_profileWilayasProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AgencyTopBar(
        title: 'Edit profile',
        onBack: () => context.go('/agency/profile'),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 3),
      body: profile.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () => ref.invalidate(agencyProfileProvider),
          ),
        ),
        data: (value) {
          if (!_initialized) {
            _initialized = true;
            _original = value;
            _name.text = value.name;
            _email.text = value.email ?? '';
            _phone.text = displayAlgerianPhone(value.phone);
            _city.text = value.city ?? '';
            _address.text = value.address ?? '';
            _description.text = value.description ?? '';
            _website.text = value.website ?? '';
            _wilaya = value.wilayaCode;
          }
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(SafraSpacing.screen),
              children: [
                _ProfileIdentity(profile: value),
                const SizedBox(height: SafraSpacing.section),
                _field(_name, 'Agency name', requiredField: true),
                const SizedBox(height: SafraSpacing.lg),
                _field(
                  _email,
                  'Contact email',
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: SafraSpacing.lg),
                _field(
                  _phone,
                  'Contact phone',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: SafraSpacing.lg),
                if (wilayas.isNotEmpty)
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: wilayas.any((item) => item.code == _wilaya)
                        ? _wilaya
                        : null,
                    decoration: InputDecoration(
                      labelText: translateUi(context, 'Wilaya'),
                    ),
                    items: wilayas
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.code,
                            child: LocalizedText(
                              '${item.code} · ${item.localizedLabel(context)}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _wilaya = value),
                  ),
                const SizedBox(height: SafraSpacing.lg),
                _field(_city, 'City'),
                const SizedBox(height: SafraSpacing.lg),
                _field(_address, 'Address', maxLines: 2),
                const SizedBox(height: SafraSpacing.lg),
                _field(_description, 'Description', maxLines: 4),
                const SizedBox(height: SafraSpacing.lg),
                _field(
                  _website,
                  'Website URL',
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: SafraSpacing.section),
                OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () => context.go('/agency/profile'),
                  child: const LocalizedText('Cancel'),
                ),
                const SizedBox(height: SafraSpacing.sm),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const LocalizedText('Save changes'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool requiredField = false,

    int maxLines = 1,
    TextInputType? keyboardType,
  }) => TextFormField(
    controller: controller,
    enabled: !_saving,
    maxLines: maxLines,
    keyboardType: keyboardType,
    decoration: InputDecoration(labelText: label),
    maxLength: controller == _name
        ? 180
        : controller == _city
        ? 120
        : controller == _email
        ? 254
        : null,
    validator: (value) {
      final text = value?.trim() ?? '';
      if (requiredField && text.isEmpty) return 'Enter $label';
      if (controller == _phone && normalizedAlgerianPhone(text) == null) {
        return 'Enter a valid Algerian phone number';
      }
      if (controller == _email &&
          text.isNotEmpty &&
          text != _original.email &&
          !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
        return 'Enter a valid email address';
      }
      return null;
    },
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(agencyActionProvider.notifier).updateProfile({
        'agency_name': _name.text.trim(),
        if (normalizedAlgerianPhone(_phone.text) != _original.phone)
          'contact_phone_e164': normalizedAlgerianPhone(_phone.text),
        if (_email.text.trim() != (_original.email ?? ''))
          'contact_email': _email.text.trim().isEmpty
              ? null
              : _email.text.trim(),
        if (_wilaya != _original.wilayaCode) 'wilaya_code': _wilaya,
        'city': _city.text.trim().isEmpty ? null : _city.text.trim(),
        'address_text': _address.text.trim().isEmpty
            ? null
            : _address.text.trim(),
        'description': _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        'website_url': _website.text.trim().isEmpty
            ? null
            : _website.text.trim(),
      });
      if (mounted && ModalRoute.of(context)!.isCurrent) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.success('Profile updated'));
        context.go('/agency/profile');
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class AgencyReservationsPage extends ConsumerStatefulWidget {
  const AgencyReservationsPage({required this.tripId, super.key});
  final String tripId;

  @override
  ConsumerState<AgencyReservationsPage> createState() =>
      _AgencyReservationsPageState();
}

class _AgencyReservationsPageState
    extends ConsumerState<AgencyReservationsPage> {
  String? _status;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final query = AgencyReservationQuery(widget.tripId, _status);
    final reservations = ref.watch(agencyReservationsProvider(query));
    final available = ref
        .watch(tripDetailsProvider(widget.tripId))
        .valueOrNull
        ?.availableSeats;
    final mutation = ref.watch(agencyReservationMutationProvider);
    return Scaffold(
      appBar: AgencyTopBar(
        title: 'Requests',
        actions: [
          IconButton(
            tooltip: translateUi(context, 'Refresh requests'),
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(agencyReservationsProvider(query));
              ref.invalidate(tripDetailsProvider(widget.tripId));
            },
          ),
        ],
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: reservations.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () => ref.invalidate(agencyReservationsProvider(query)),
          ),
        ),
        data: (items) {
          final filtered = items
              .where(
                (item) =>
                    _search.isEmpty ||
                    (item.primaryName ?? '').toLowerCase().contains(
                      _search.toLowerCase(),
                    ) ||
                    item.referenceCode.toLowerCase().contains(
                      _search.toLowerCase(),
                    ),
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.all(SafraSpacing.screen),
            children: [
              LocalizedText(
                '${items.length} Requests',
                style: SafraTypography.sectionHeading,
              ),
              const SizedBox(height: SafraSpacing.sm),
              Row(
                children: [
                  const Icon(
                    Icons.event_seat_outlined,
                    size: 18,
                    color: SafraColors.muted,
                  ),
                  const SizedBox(width: 6),
                  LocalizedText(
                    'Capacity remaining',
                    style: SafraTypography.secondary,
                  ),
                  const Spacer(),
                  LocalizedText(
                    available?.toString() ?? '\u2014',
                    style: SafraTypography.cardTitle,
                  ),
                ],
              ),
              const SizedBox(height: SafraSpacing.md),
              AgencySearchField(
                hintText: translateUi(context, 'Search traveler name…'),
                onChanged: (value) => setState(() => _search = value),
              ),
              const SizedBox(height: SafraSpacing.md),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final status in const [
                      null,
                      'pending_review',
                      'confirmed',
                      'waitlisted',
                      'cancellation_requested',
                      'rejected',
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: SafraSpacing.sm,
                        ),
                        child: ChoiceChip(
                          label: LocalizedText(
                            status == null ? 'All' : _titleCase(status),
                          ),
                          selected: _status == status,
                          onSelected: (_) => setState(() => _status = status),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: SafraSpacing.lg),
              if (filtered.isEmpty)
                const SafraEmptyCard(message: 'No reservation requests found.')
              else
                for (final reservation in filtered)
                  _ReservationCard(
                    reservation: reservation,
                    busy: mutation[reservation.id] == true,
                    onTap: () =>
                        context.push('/agency/reservations/${reservation.id}'),
                    onDecision: (decision) => _decide(reservation, decision),
                  ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _decide(AgencyReservation reservation, String decision) async {
    if (decision == 'approve_cancellation') {
      final approve = await _confirmCancellation(context, reservation);
      if (!mounted || !approve) return;
    }
    try {
      await ref
          .read(agencyReservationMutationProvider.notifier)
          .decide(widget.tripId, reservation.id, decision);
      if (!mounted) return;
      ref.invalidate(
        agencyReservationsProvider(
          AgencyReservationQuery(widget.tripId, _status),
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(switch (decision) {
        'approve_cancellation' => SafraFeedback.success(
          'Cancellation approved',
        ),
        'confirm' => SafraFeedback.success('Reservation confirmed'),
        _ => SafraFeedback.status('Reservation rejected', 'rejected'),
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      final suffix = error.code == 'INSUFFICIENT_CAPACITY'
          ? ' There is not enough capacity for this request.'
          : '';
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.error('${error.message}$suffix'));
    }
  }
}

class AgencyReservationDetailPage extends ConsumerWidget {
  const AgencyReservationDetailPage({required this.reservationId, super.key});
  final String reservationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservation = ref.watch(agencyReservationProvider(reservationId));
    if (reservation.valueOrNull != null || !reservation.isLoading) {
      markStartupContentReady(
        ref,
        context,
        routePath: '/agency/reservations/$reservationId',
      );
    }
    final busy =
        ref.watch(agencyReservationMutationProvider)[reservationId] == true;
    return Scaffold(
      appBar: const AgencyTopBar(title: 'Details'),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: reservation.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () =>
                ref.invalidate(agencyReservationProvider(reservationId)),
          ),
        ),
        data: (item) => ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
            LocalizedText(
              item.participants.isEmpty
                  ? (item.tripTitle ?? 'Reservation request')
                  : item.participants.first.fullName,
              style: SafraTypography.pageTitle,
            ),
            const SizedBox(height: SafraSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AgencyStatusBadge(status: item.status),
            ),
            ExpansionTile(
              title: const LocalizedText('Booking reference'),
              children: [SelectableText(item.referenceCode)],
            ),
            const SizedBox(height: SafraSpacing.section),
            LocalizedText(
              '${item.seatCount} spot(s)',
              style: SafraTypography.sectionHeading,
            ),
            if (item.participants.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: SafraSpacing.xs),
                child: LocalizedText(
                  'Traveler request',
                  style: SafraTypography.secondary,
                ),
              ),
            const SizedBox(height: SafraSpacing.lg),
            for (final participant in item.participants)
              Card(
                elevation: 0,
                child: ListTile(
                  leading: CircleAvatar(
                    child: LocalizedText('${participant.order}'),
                  ),
                  title: LocalizedText(participant.fullName, translate: false),
                  subtitle: LocalizedText(
                    [
                      participant.phone == null
                          ? null
                          : displayAlgerianPhone(participant.phone),
                      participant.email,
                    ].whereType<String>().join(' · '),
                  ),
                ),
              ),
            for (final answer in item.answers)
              AgencyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.questionLabels[answer.fieldId] ??
                          'Registration answer',
                      style: SafraTypography.cardTitle,
                    ),
                    if (answer.participantOrder != null)
                      Text(
                        'Participant ${answer.participantOrder}',
                        style: SafraTypography.caption,
                      ),
                    if (answer.value != null)
                      Text(
                        answer.value is List
                            ? (answer.value as List).join(', ')
                            : answer.value.toString(),
                      ),
                    for (final file in answer.files)
                      _AttachmentTile(file: file),
                  ],
                ),
              ),
            if (item.nextAction != null) ...[
              const SizedBox(height: SafraSpacing.lg),
              LocalizedText(item.nextAction!, style: SafraTypography.secondary),
            ],
            if (item.status == 'cancellation_requested')
              FilledButton(
                onPressed: busy
                    ? null
                    : () => _decide(context, ref, item, 'approve_cancellation'),
                child: LocalizedText(
                  busy ? 'Approving...' : 'Approve cancellation',
                ),
              ),
            if (item.status == 'waitlisted')
              FilledButton(
                onPressed: busy
                    ? null
                    : () => _decide(context, ref, item, 'confirm'),
                child: const LocalizedText('Confirm from waiting list'),
              ),
            if (item.status == 'pending_review') ...[
              const SizedBox(height: SafraSpacing.section),
              FilledButton(
                onPressed: busy
                    ? null
                    : () => _decide(context, ref, item, 'confirm'),
                child: LocalizedText(
                  'Approve request (${item.seatCount} spots)',
                ),
              ),
              const SizedBox(height: SafraSpacing.sm),
              OutlinedButton(
                style: safraOutlineButtonStyle(foreground: SafraColors.error),
                onPressed: busy
                    ? null
                    : () => _decide(context, ref, item, 'reject'),
                child: const LocalizedText('Reject with reason'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    AgencyReservation item,
    String decision,
  ) async {
    if (decision == 'approve_cancellation') {
      final approve = await _confirmCancellation(context, item);
      if (!context.mounted || !approve) return;
    }
    if (item.status == 'waitlisted' && decision == 'confirm') {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const LocalizedText('Confirm waiting traveler?'),
          content: LocalizedText(
            'Reserve ${item.seatCount} seat(s) for ${item.primaryName ?? 'this traveler'}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const LocalizedText('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const LocalizedText('Confirm'),
            ),
          ],
        ),
      );
      if (!context.mounted || confirm != true) return;
    }
    final reason = decision == 'reject' ? await _reasonDialog(context) : null;
    if (!context.mounted) return;
    if (decision == 'reject' && reason == null) return;
    try {
      await ref
          .read(agencyReservationMutationProvider.notifier)
          .decide(item.tripId, item.id, decision, reason: reason);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Request updated'));
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
    }
  }

  Future<String?> _reasonDialog(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LocalizedText('Reason for rejection'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: translateUi(context, 'Optional reason'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SafraColors.error),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const LocalizedText('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}

class _AttachmentTile extends ConsumerStatefulWidget {
  const _AttachmentTile({required this.file});
  final AnswerAttachment file;

  @override
  ConsumerState<_AttachmentTile> createState() => _AttachmentTileState();
}

class _AttachmentTileState extends ConsumerState<_AttachmentTile> {
  bool _busy = false;

  static const _imageTypes = {'image/jpeg', 'image/png', 'image/webp'};

  Future<void> _open() async {
    if (_busy) return;
    final file = widget.file;
    final mimeType = file.mimeType.toLowerCase();
    if (!_imageTypes.contains(mimeType) &&
        !AttachmentOpener.canOpenNatively(mimeType)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SafraFeedback.error(
          'No preview is available for this file type. Use Download instead.',
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final bytes = await ref
          .read(filesRepositoryProvider)
          .downloadAttachment(file.id);
      if (!mounted) return;
      if (_imageTypes.contains(mimeType)) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _AttachmentImagePreview(file: file, bytes: bytes),
          ),
        );
      } else {
        final opened = await ref
            .read(attachmentOpenerProvider)
            .open(file, bytes);
        if (mounted && !opened) {
          ScaffoldMessenger.of(context).showSnackBar(
            SafraFeedback.error(
              'No app can open this file. Use Download instead.',
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(_attachmentError(error)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = widget.file;
      final bytes = await ref
          .read(filesRepositoryProvider)
          .downloadAttachment(file.id);
      if (!mounted) return;
      await FilePicker.saveFile(
        fileName: file.filename.split(RegExp(r'[/\\]')).last,
        bytes: bytes,
        mimeType: file.mimeType,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(_attachmentError(error)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = widget.file;
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: _busy ? null : _open,
        leading: Icon(
          _imageTypes.contains(file.mimeType.toLowerCase())
              ? Icons.image_outlined
              : file.mimeType.toLowerCase() == 'application/pdf'
              ? Icons.picture_as_pdf_outlined
              : Icons.insert_drive_file_outlined,
        ),
        title: Text(file.filename),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                file.mimeType,
                if (file.sizeBytes != null)
                  '${(file.sizeBytes! / 1024).toStringAsFixed(1)} KB',
              ].join(' / '),
            ),
            LocalizedText('Tap to open', style: SafraTypography.caption),
          ],
        ),
        trailing: _busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : IconButton(
                tooltip: translateUi(context, 'Download attachment'),
                onPressed: _download,
                icon: const Icon(Icons.download_outlined),
              ),
      ),
    );
  }
}

String _attachmentError(Object error) {
  if (error is ApiException && error.code == 'OFFLINE_ACTION') {
    return 'Connect to the internet to open or download this attachment.';
  }
  final statusCode = error is ApiException
      ? error.statusCode
      : error is DioException
      ? error.response?.statusCode
      : null;
  if (statusCode != null) {
    if (statusCode == 403) return 'You do not have access to this attachment.';
    if (statusCode == 404) return 'This attachment is no longer available.';
  }
  return 'Could not open the attachment. Check your connection and try again.';
}

class _AttachmentImagePreview extends StatelessWidget {
  const _AttachmentImagePreview({required this.file, required this.bytes});

  final AnswerAttachment file;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text(file.filename, overflow: TextOverflow.ellipsis),
    ),
    body: SafeArea(
      child: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 5,
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const LocalizedText(
              'This image could not be displayed.',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
    ),
  );
}

class AgencyParticipantsPage extends ConsumerStatefulWidget {
  const AgencyParticipantsPage({required this.tripId, super.key});
  final String tripId;

  @override
  ConsumerState<AgencyParticipantsPage> createState() =>
      _AgencyParticipantsPageState();
}

class _AgencyParticipantsPageState
    extends ConsumerState<AgencyParticipantsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final participants = ref.watch(agencyParticipantsProvider(widget.tripId));
    return Scaffold(
      appBar: const AgencyTopBar(title: 'Participants Roster'),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: participants.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () =>
                ref.invalidate(agencyParticipantsProvider(widget.tripId)),
          ),
        ),
        data: (items) {
          final filtered = items
              .where(
                (participant) => participant.fullName.toLowerCase().contains(
                  _query.trim().toLowerCase(),
                ),
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.all(SafraSpacing.screen),
            children: [
              Row(
                children: [
                  Expanded(
                    child: LocalizedText(
                      '${items.length} Confirmed Travelers',
                      style: SafraTypography.sectionHeading,
                    ),
                  ),
                  LocalizedText('Capacity', style: SafraTypography.secondary),
                ],
              ),
              const SizedBox(height: SafraSpacing.md),
              AgencySearchField(
                hintText: translateUi(context, 'Search traveler name...'),
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: SafraSpacing.lg),
              if (filtered.isEmpty)
                const SafraEmptyCard(message: 'No confirmed participants yet.')
              else
                for (final participant in filtered)
                  AgencyCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: SafraColors.neutralSurface,
                          foregroundColor: SafraColors.neutralText,
                          child: LocalizedText('${participant.order}'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LocalizedText(
                                participant.fullName,
                                style: SafraTypography.cardTitle,
                              ),
                              const SizedBox(height: 3),
                              LocalizedText(
                                participant.phone == null
                                    ? translateUi(context, 'No phone')
                                    : displayAlgerianPhone(participant.phone),
                                translate: false,
                                style: SafraTypography.secondary,
                              ),
                            ],
                          ),
                        ),
                        const AgencyStatusBadge(status: 'confirmed'),
                      ],
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class AgencyWaitingListPage extends ConsumerWidget {
  const AgencyWaitingListPage({required this.tripId, super.key});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(agencyWaitingListProvider(tripId));
    return Scaffold(
      appBar: const AgencyTopBar(title: 'Waiting List Queue'),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: waiting.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () => ref.invalidate(agencyWaitingListProvider(tripId)),
          ),
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
            Row(
              children: [
                const Icon(
                  Icons.event_seat_outlined,
                  color: SafraColors.infoText,
                ),
                const SizedBox(width: 8),
                LocalizedText(
                  'Available places',
                  style: SafraTypography.secondary,
                ),
                const Spacer(),
                LocalizedText('—', style: SafraTypography.sectionHeading),
              ],
            ),
            const SizedBox(height: SafraSpacing.sm),
            LocalizedText(
              'Offer opened seats to waiting travelers in queue order.',
              style: SafraTypography.secondary,
            ),
            const SizedBox(height: SafraSpacing.lg),
            if (items.isEmpty)
              const SafraEmptyCard(message: 'The waiting list is empty.')
            else
              for (var index = 0; index < items.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: SafraSpacing.sm),
                  child: AgencyCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: SafraColors.neutralSurface,
                          foregroundColor: SafraColors.neutralText,
                          child: LocalizedText('${index + 1}'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LocalizedText(
                                items[index].primaryName ?? 'Traveler request',
                                style: SafraTypography.cardTitle,
                              ),
                              const SizedBox(height: 3),
                              LocalizedText(
                                '${items[index].seatCount} spot(s) · Waiting queue',
                                style: SafraTypography.secondary,
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push(
                            '/agency/reservations/${items[index].id}',
                          ),
                          child: const LocalizedText('Review'),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class AgencyFormBuilderPage extends ConsumerStatefulWidget {
  const AgencyFormBuilderPage({required this.tripId, super.key});
  final String tripId;

  @override
  ConsumerState<AgencyFormBuilderPage> createState() =>
      _AgencyFormBuilderPageState();
}

class _AgencyFormBuilderPageState extends ConsumerState<AgencyFormBuilderPage> {
  final _title = TextEditingController(text: 'Registration form');
  final _instructions = TextEditingController();
  final List<AgencyFormFieldDraft> _fields = [];
  bool _initialized = false;
  String? _revision;
  bool _saving = false;
  bool _dirty = false;

  void _change(VoidCallback edit) {
    setState(() {
      edit();
      _dirty = true;
    });
  }

  void _textChanged(String _) {
    if (!_dirty) setState(() => _dirty = true);
  }

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(agencyFormProvider(widget.tripId));
    final savedForm = loaded.valueOrNull;
    if (!_initialized && savedForm != null) {
      _initialized = true;
      _revision = savedForm.revision;
      _title.text = savedForm.title;
      _instructions.text = savedForm.instructions ?? '';
      _fields.addAll(savedForm.fields.map(AgencyFormFieldDraft.fromModel));
    }
    return Scaffold(
      appBar: AgencyTopBar(
        title: 'Form Builder',
        actions: [
          TextButton(
            onPressed: _fields.isEmpty
                ? null
                : () => context.push(
                    '/agency/trips/${widget.tripId}/form/preview',
                    extra: AgencyFormPreviewData(
                      title: _title.text,
                      instructions: _instructions.text,
                      fields: _fields,
                    ),
                  ),
            child: const LocalizedText('Preview'),
          ),
        ],
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: loaded.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () => ref.invalidate(agencyFormProvider(widget.tripId)),
          ),
        ),
        data: (form) {
          return AbsorbPointer(
            absorbing: _saving,
            child: ListView(
              padding: const EdgeInsets.all(SafraSpacing.screen),
              children: [
                LocalizedText(
                  'Registration Questions',
                  style: SafraTypography.pageTitle.copyWith(fontSize: 22),
                ),
                const SizedBox(height: SafraSpacing.sm),
                LocalizedText(
                  'Publish changes to update questions for new reservations.',
                  style: SafraTypography.body,
                ),
                const SizedBox(height: SafraSpacing.section),
                TextField(
                  controller: _title,
                  onChanged: _textChanged,
                  decoration: InputDecoration(
                    labelText: translateUi(context, 'Form title'),
                  ),
                ),
                const SizedBox(height: SafraSpacing.lg),
                TextField(
                  controller: _instructions,
                  onChanged: _textChanged,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: translateUi(context, 'Instructions'),
                  ),
                ),
                const SizedBox(height: SafraSpacing.section),
                for (var index = 0; index < _fields.length; index++)
                  _FormFieldCard(
                    field: _fields[index],
                    moveUp: index == 0
                        ? null
                        : () => _change(
                            () => _fields.insert(
                              index - 1,
                              _fields.removeAt(index),
                            ),
                          ),
                    moveDown: index + 1 == _fields.length
                        ? null
                        : () => _change(
                            () => _fields.insert(
                              index + 1,
                              _fields.removeAt(index),
                            ),
                          ),
                    onEdit: () => _editField(index),
                    onDelete: () => _change(() => _fields.removeAt(index)),
                  ),
                const SizedBox(height: SafraSpacing.md),
                OutlinedButton.icon(
                  onPressed: _addField,
                  icon: const Icon(Icons.add),
                  label: const LocalizedText('Add question field'),
                ),
                const SizedBox(height: SafraSpacing.section),
                FilledButton(
                  onPressed: _saving || !_dirty ? null : () => _save(),
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const LocalizedText('Save draft'),
                ),
                if (_fields.isNotEmpty) ...[
                  const SizedBox(height: SafraSpacing.sm),
                  OutlinedButton(
                    onPressed:
                        _saving ||
                            (!_dirty &&
                                (form.versionStatus != 'draft' ||
                                    form.id == null))
                        ? null
                        : () => _save(publish: true),
                    child: const LocalizedText('Publish registration form'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _addField() => _change(
    () => _fields.add(
      AgencyFormFieldDraft(
        fieldKey: 'question_${const Uuid().v4()}',
        label: 'New question',
        fieldType: 'text',
        answerScope: 'participant',
        required: false,
      ),
    ),
  );

  Future<void> _editField(int index) async {
    final field = _fields[index];
    final edited = await showModalBottomSheet<AgencyFormFieldDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: SafeArea(top: false, child: _FormFieldEditorSheet(field: field)),
      ),
    );
    if (edited != null && mounted) {
      _change(() => _fields[index] = edited);
    }
  }

  Future<void> _save({bool publish = false}) async {
    if (_fields.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.warning('Add at least one question.'));
      return;
    }
    setState(() => _saving = true);
    try {
      final repo = ref.read(agencyRepositoryProvider);
      if (_dirty) {
        final draft = await repo.saveFormDraft(widget.tripId, {
          'expected_revision': _revision,
          'title': _title.text.trim(),
          'instructions': _instructions.text.trim().isEmpty
              ? null
              : _instructions.text.trim(),
          'fields': _fields
              .asMap()
              .entries
              .map((entry) => entry.value.toJson(entry.key))
              .toList(),
        });
        _revision = draft.revision;
        _dirty = false;
        if (mounted && publish) {
          ref.invalidate(agencyFormProvider(widget.tripId));
        }
      }
      if (publish) {
        final current = await repo.publishForm(
          widget.tripId,
          revision: _revision,
        );
        _revision = current.revision;
      }
      if (!mounted) return;
      ref.invalidate(agencyFormProvider(widget.tripId));
      ScaffoldMessenger.of(context).showSnackBar(
        SafraFeedback.success(
          publish ? 'Registration form published' : 'Registration form saved',
        ),
      );
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class AgencyFormPreviewPage extends StatelessWidget {
  const AgencyFormPreviewPage({required this.data, super.key});
  final AgencyFormPreviewData data;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgencyTopBar(title: 'Form Preview'),
    bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
    body: ListView(
      padding: const EdgeInsets.all(SafraSpacing.screen),
      children: [
        LocalizedText(
          'Traveler View Simulator',
          style: SafraTypography.pageTitle,
        ),
        const SizedBox(height: SafraSpacing.sm),
        LocalizedText(
          'This is how travelers will see and fill out the form.',
          style: SafraTypography.body,
        ),
        const SizedBox(height: SafraSpacing.section),
        LocalizedText(
          data.title,
          translate: false,
          style: SafraTypography.sectionHeading,
        ),
        if (data.instructions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: SafraSpacing.sm),
            child: LocalizedText(
              data.instructions,
              translate: false,
              style: SafraTypography.secondary,
            ),
          ),
        const SizedBox(height: SafraSpacing.section),
        for (final field in data.fields)
          Padding(
            padding: const EdgeInsets.only(bottom: SafraSpacing.lg),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: '${field.label}${field.required ? ' *' : ''}',
              ),
              child: LocalizedText(_fieldHint(field.fieldType)),
            ),
          ),
        const SizedBox(height: SafraSpacing.lg),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const LocalizedText('Edit form questions'),
        ),
      ],
    ),
  );

  String _fieldHint(String type) => switch (type) {
    'file' => 'Attach a file',
    'date' => 'Select a date',
    'single_choice' || 'multiple_choice' => 'Choose an option',
    'textarea' => 'Enter a longer answer',
    _ => 'Enter an answer',
  };
}

class AgencyAnnouncementPage extends ConsumerStatefulWidget {
  const AgencyAnnouncementPage({required this.tripId, super.key});
  final String tripId;
  @override
  ConsumerState<AgencyAnnouncementPage> createState() =>
      _AgencyAnnouncementPageState();
}

class _AgencyAnnouncementPageState
    extends ConsumerState<AgencyAnnouncementPage> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  bool _urgent = false;
  bool _sending = false;
  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const AgencyTopBar(title: 'Broadcast Announcement'),
    body: ListView(
      padding: const EdgeInsets.all(SafraSpacing.screen),
      children: [
        LocalizedText(
          'Message to accepted travelers',
          style: SafraTypography.pageTitle,
        ),
        const SizedBox(height: SafraSpacing.sm),
        AgencyCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.map_outlined, color: SafraColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: LocalizedText(
                  'Target expedition · confirmed travelers',
                  style: SafraTypography.secondary.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: SafraSpacing.section),
        TextField(
          controller: _title,
          decoration: InputDecoration(
            labelText: translateUi(context, 'Announcement title'),
          ),
        ),
        const SizedBox(height: SafraSpacing.lg),
        TextField(
          controller: _body,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: translateUi(context, 'Message to accepted travelers'),
          ),
        ),
        const SizedBox(height: SafraSpacing.md),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const LocalizedText('Mark as urgent'),
          subtitle: const LocalizedText(
            'This will trigger an urgent notification for travelers.',
          ),
          value: _urgent,
          onChanged: (value) => setState(() => _urgent = value),
        ),
        const SizedBox(height: SafraSpacing.section),
        FilledButton(
          onPressed: _sending ? null : _publish,
          child: _sending
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const LocalizedText('Publish announcement'),
        ),
      ],
    ),
  );
  Future<void> _publish() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.warning('Enter a title and message.'));
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(agencyRepositoryProvider).publishAnnouncement(
        widget.tripId,
        {
          'title': _title.text.trim(),
          'body': _body.text.trim(),
          'is_urgent': _urgent,
        },
      );
      if (!mounted) return;
      ref.invalidate(agencyAnnouncementsProvider(widget.tripId));
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Announcement published'));
      context.pop();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}

class AgencyMediaPage extends ConsumerStatefulWidget {
  const AgencyMediaPage({required this.tripId, super.key});

  final String tripId;

  @override
  ConsumerState<AgencyMediaPage> createState() => _AgencyMediaPageState();
}

class _AgencyMediaPageState extends ConsumerState<AgencyMediaPage> {
  double? _progress;
  bool _busy = false;
  String? _filename;
  String? _mime;
  Uint8List? _bytes;

  @override
  Widget build(BuildContext context) {
    final cover = ref.watch(agencyCoverProvider(widget.tripId));
    return Scaffold(
      appBar: AppBar(title: const LocalizedText('Trip media')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
            const LocalizedText(
              'Public cover image',
              style: SafraTypography.pageTitle,
            ),
            const SizedBox(height: SafraSpacing.sm),
            const LocalizedText(
              'Choose a JPEG, PNG or WEBP image up to 10 MB.',
            ),
            const SizedBox(height: SafraSpacing.section),
            ...cover.when<List<Widget>>(
              loading: () => [const LinearProgressIndicator()],
              error: (error, _) => [
                SafraErrorCard(
                  message: _message(error),
                  onRetry: () =>
                      ref.invalidate(agencyCoverProvider(widget.tripId)),
                ),
              ],
              data: (saved) => [
                if (_bytes != null || saved != null)
                  ClipRRect(
                    borderRadius: SafraShapes.cardRadius,
                    child: _bytes != null
                        ? Image.memory(
                            _bytes!,
                            height: 180,
                            fit: BoxFit.cover,
                            semanticLabel: translateUi(
                              context,
                              'Selected cover',
                            ),
                          )
                        : Image.network(
                            saved!.url,
                            height: 180,
                            fit: BoxFit.cover,
                            semanticLabel: translateUi(context, 'Saved cover'),
                            errorBuilder: (_, _, _) => const LocalizedText(
                              'Saved cover image could not be displayed.',
                            ),
                          ),
                  ),
                if (_filename != null)
                  LocalizedText(_filename!, style: SafraTypography.secondary),
                if (_progress != null)
                  LinearProgressIndicator(value: _progress),
                const SizedBox(height: SafraSpacing.lg),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _pick,
                  icon: const Icon(Icons.image_outlined),
                  label: LocalizedText(
                    _bytes != null || saved != null
                        ? 'Choose a different image'
                        : 'Choose image',
                  ),
                ),
                if (_bytes != null) ...[
                  TextButton(
                    onPressed: _busy ? null : () => setState(_clearSelection),
                    child: const LocalizedText('Remove selection'),
                  ),
                  FilledButton(
                    onPressed: _busy ? null : () => _upload(saved),
                    child: LocalizedText(
                      _progress != null
                          ? 'Uploading...'
                          : saved == null
                          ? 'Upload cover'
                          : 'Replace cover',
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _clearSelection() {
    _bytes = null;
    _mime = null;
    _filename = null;
  }

  Future<void> _pick() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null || !mounted) return;
      final mime = switch (file.extension?.toLowerCase()) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => null,
      };
      final size = await file.length();
      if (mime == null || size > 10 * 1024 * 1024 || size == 0) {
        throw const FormatException(
          'Choose a JPEG, PNG or WEBP image up to 10 MB.',
        );
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _filename = file.name;
        _bytes = bytes;
        _mime = mime;
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SafraFeedback.error(
            error is FormatException
                ? error.message
                : 'Could not read the selected image.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload(AgencyTripCover? saved) async {
    if (_busy || _bytes == null) return;
    setState(() {
      _busy = true;
      _progress = 0;
    });
    try {
      await ref
          .read(agencyRepositoryProvider)
          .uploadTripImage(
            widget.tripId,
            _bytes!,
            _filename!,
            _mime!,
            isCover: true,
            replaceCoverId: saved?.fileId,
            onSendProgress: (sent, total) {
              if (mounted && total > 0) {
                setState(() => _progress = sent / total);
              }
            },
          );
      if (!mounted) return;
      setState(_clearSelection);
      ref.invalidate(agencyCoverProvider(widget.tripId));
      ref.invalidate(tripDetailsProvider(widget.tripId));
      ref.invalidate(exploreTripsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Cover image uploaded'));
    } catch (error) {
      if (!mounted) return;
      ref.invalidate(agencyCoverProvider(widget.tripId));
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.error(_message(error)));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
    }
  }
}

class AgencyAlertsPage extends StatelessWidget {
  const AgencyAlertsPage({super.key});

  @override
  Widget build(BuildContext context) => NotificationsPage(
    bottomNavigationBar: const AgencyBottomBar(currentIndex: 2),
    onOpen: (item) {
      if (item.relatedReservationId != null) {
        context.push('/agency/reservations/${item.relatedReservationId}');
      } else if (item.relatedTripId != null) {
        context.push('/agency/trips/${item.relatedTripId}');
      }
    },
  );
}

class _ProfileSummary extends StatelessWidget {
  const _ProfileSummary({required this.profile});
  final AgencyProfile profile;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: SafraShapes.cardRadius,
      side: SafraShapes.border,
    ),
    child: ListTile(
      onTap: () => context.push('/agency/profile'),
      leading: CircleAvatar(
        backgroundColor: SafraColors.sage,
        foregroundColor: SafraColors.primary,
        child: LocalizedText(
          profile.name.isEmpty ? 'A' : profile.name[0].toUpperCase(),
          translate: false,
        ),
      ),
      title: LocalizedText(
        profile.name,
        translate: false,
        style: SafraTypography.cardTitle,
      ),
      subtitle: LocalizedText(
        '${profile.city ?? translateUi(context, 'Algeria')} · ${localizedStatus(context, profile.verificationStatus)}',
        translate: false,
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class _DashboardMetrics extends StatelessWidget {
  const _DashboardMetrics({required this.trips, required this.reservations});
  final List<AgencyTrip>? trips;
  final List<AgencyReservation>? reservations;

  @override
  Widget build(BuildContext context) {
    final active = trips?.where((trip) => trip.status == 'published').length;
    final pending = reservations
        ?.where((item) => item.status == 'pending_review')
        .length;
    final confirmed = reservations
        ?.where((item) => item.status == 'confirmed')
        .fold<int>(0, (total, item) => total + item.seatCount);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AgencyMetricCard(
            label: 'Active trips',
            value: active,
            icon: Icons.map_outlined,
            description: 'Published expeditions',
            tone: SafraStatusTone.positive,
          ),
          const SizedBox(width: SafraSpacing.sm),
          AgencyMetricCard(
            label: 'Requests',
            value: pending,
            icon: Icons.inbox_outlined,
            description: 'Pending requests in recent reservations',
            tone: SafraStatusTone.notice,
          ),
          const SizedBox(width: SafraSpacing.sm),
          AgencyMetricCard(
            label: 'Confirmed',
            value: confirmed,
            icon: Icons.people_outline,
            description: 'Confirmed travelers in recent reservations',
            tone: SafraStatusTone.information,
          ),
        ],
      ),
    );
  }
}

class _DashboardTrips extends StatelessWidget {
  const _DashboardTrips({required this.trips});
  final List<AgencyTrip> trips;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AgencySectionHeading(
        title: 'Active Trips',
        action: TextButton(
          onPressed: () => context.go('/agency/trips'),
          child: const LocalizedText('View all'),
        ),
      ),
      const SizedBox(height: SafraSpacing.sm),
      if (trips.isEmpty)
        const SafraEmptyCard(message: 'No trips yet.')
      else
        ...trips
            .take(3)
            .map(
              (trip) => AgencyTripCard(
                trip: trip,
                onTap: () => context.push('/agency/trips/${trip.id}'),
              ),
            ),
      const SizedBox(height: SafraSpacing.section),
      AgencyCard(
        color: SafraColors.warmSand,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.campaign_outlined,
              color: SafraColors.noticeText,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LocalizedText(
                'Keep travelers informed with a clear trip announcement.',
                style: SafraTypography.secondary.copyWith(
                  color: AgencyDesign.text,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ManagementSummary extends StatelessWidget {
  const _ManagementSummary({required this.trip});

  final AgencyTrip trip;

  @override
  Widget build(BuildContext context) {
    final totalDays = trip.endsAt.difference(trip.startsAt).inDays;
    final durationLabel = totalDays <= 1 ? '1 day' : '$totalDays days';
    return AgencyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LocalizedText(
                  trip.title,
                  translate: false,
                  style: SafraTypography.cardTitle,
                ),
              ),
              AgencyStatusBadge(status: trip.status),
            ],
          ),
          const SizedBox(height: 8),
          LocalizedText(
            '${localizedShortDate(context, trip.startsAt)} – ${localizedShortDate(context, trip.endsAt)} · ${translateVisibleUi(context, durationLabel)}',
            style: SafraTypography.secondary,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.people_outline,
                size: 17,
                color: AgencyDesign.muted,
              ),
              const SizedBox(width: 6),
              LocalizedText(
                '0/${trip.capacity} confirmed',
                style: SafraTypography.secondary,
              ),
              const Spacer(),
              LocalizedText('Occupancy: 0%', style: SafraTypography.secondary),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentReservations extends StatelessWidget {
  const _RecentReservations({required this.reservations});

  final List<AgencyReservation> reservations;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AgencySectionHeading(title: 'Recent Requests'),
        const SizedBox(height: SafraSpacing.sm),
        if (reservations.isEmpty)
          const SafraEmptyCard(message: 'No reservation requests yet.')
        else
          for (final reservation in reservations)
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: SafraSpacing.sm),
              child: ListTile(
                title: LocalizedText(
                  reservation.primaryName ?? 'Traveler request',
                  translate: false,
                ),
                subtitle: LocalizedText('${reservation.seatCount} spot(s)'),
                trailing: AgencyStatusBadge(status: reservation.status),
                onTap: () =>
                    context.push('/agency/reservations/${reservation.id}'),
              ),
            ),
      ],
    );
  }
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();
  @override
  Widget build(BuildContext context) => const Column(
    children: [LinearProgressIndicator(), SizedBox(height: 100)],
  );
}

// ignore: unused_element
class _ManagementAction extends StatelessWidget {
  const _ManagementAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: SafraSpacing.sm),
    child: ListTile(
      onTap: onTap,
      leading: Icon(icon, color: SafraColors.muted),
      title: LocalizedText(title, style: SafraTypography.cardTitle),
      subtitle: LocalizedText(subtitle, style: SafraTypography.secondary),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

Future<bool> _confirmCancellation(
  BuildContext context,
  AgencyReservation reservation,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const LocalizedText('Approve cancellation?'),
        content: LocalizedText(
          'Cancel the reservation for ${reservation.primaryName ?? 'this traveler'} and release ${reservation.seatCount} reserved seat(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const LocalizedText('Keep reservation'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const LocalizedText('Approve'),
          ),
        ],
      ),
    ) ??
    false;

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({
    required this.reservation,
    required this.busy,
    required this.onTap,
    required this.onDecision,
  });
  final AgencyReservation reservation;
  final bool busy;
  final VoidCallback onTap;
  final ValueChanged<String> onDecision;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: SafraSpacing.sm),
    child: Padding(
      padding: const EdgeInsets.all(SafraSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            onTap: onTap,
            title: LocalizedText(
              reservation.primaryName ?? 'Traveler request',
              style: SafraTypography.cardTitle,
            ),
            subtitle: LocalizedText('${reservation.seatCount} spot(s)'),
            trailing: AgencyStatusBadge(status: reservation.status),
          ),
          if (reservation.status == 'cancellation_requested')
            FilledButton(
              onPressed: busy ? null : () => onDecision('approve_cancellation'),
              child: LocalizedText(
                busy ? 'Approving...' : 'Approve cancellation',
              ),
            ),
          if (reservation.status == 'pending_review')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: safraOutlineButtonStyle(
                      foreground: SafraColors.error,
                    ),
                    onPressed: busy ? null : () => onDecision('reject'),
                    child: const LocalizedText('Reject'),
                  ),
                ),
                const SizedBox(width: SafraSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : () => onDecision('confirm'),
                    child: busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const LocalizedText('Confirm'),
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

class _ProfileIdentity extends StatelessWidget {
  const _ProfileIdentity({required this.profile});
  final AgencyProfile profile;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(
        radius: 30,
        backgroundColor: SafraColors.sage,
        foregroundColor: SafraColors.successText,
        child: LocalizedText(
          profile.name.isEmpty ? 'A' : profile.name[0].toUpperCase(),
          style: SafraTypography.sectionHeading,
        ),
      ),
      const SizedBox(width: SafraSpacing.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LocalizedText(
              profile.name,
              translate: false,
              style: SafraTypography.cardTitle,
            ),
            AgencyStatusBadge(status: profile.verificationStatus),
            LocalizedText(
              displayAlgerianPhone(profile.phone),
              translate: false,
              style: SafraTypography.secondary,
            ),
          ],
        ),
      ),
    ],
  );
}

class AgencyFormPreviewData {
  const AgencyFormPreviewData({
    required this.title,
    required this.instructions,
    required this.fields,
  });
  final String title;
  final String instructions;
  final List<AgencyFormFieldDraft> fields;
}

class AgencyFormFieldDraft {
  AgencyFormFieldDraft({
    required this.fieldKey,
    required this.label,
    required this.fieldType,
    required this.answerScope,
    required this.required,
    this.source,
    this.options = const [],
  });
  factory AgencyFormFieldDraft.fromModel(AgencyFormField field) =>
      AgencyFormFieldDraft(
        fieldKey: field.fieldKey,
        label: field.label,
        fieldType: field.fieldType,
        answerScope: field.answerScope,
        required: field.isRequired,
        source: field,
        options: field.options,
      );
  final String fieldKey;
  final String label;
  final String fieldType;
  final String answerScope;
  final bool required;
  final AgencyFormField? source;
  final Object options;
  Map<String, dynamic> toJson(int sortOrder) => {
    'field_key': fieldKey,
    'label': label,
    'field_type': fieldType,
    'answer_scope': answerScope,
    'is_required': required,
    'options_json': options,
    'validation_json': source?.fieldType == fieldType ? source!.validation : {},
    'help_text': source?.helpText,
    'placeholder': source?.placeholder,
    'allowed_mime_types': fieldType == 'file'
        ? source?.fieldType == 'file'
              ? source!.allowedMimeTypes
              : const [
                  'application/pdf',
                  'image/jpeg',
                  'image/png',
                  'image/webp',
                ]
        : const [],
    'max_file_count': fieldType == 'file' ? source?.maxFileCount ?? 1 : null,
    'is_active': source?.isActive ?? true,
    'sort_order': sortOrder,
  };
}

class _FormFieldCard extends StatelessWidget {
  const _FormFieldCard({
    required this.field,
    required this.onEdit,
    required this.onDelete,
    required this.moveUp,
    required this.moveDown,
  });

  final AgencyFormFieldDraft field;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? moveUp;
  final VoidCallback? moveDown;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    child: ListTile(
      onTap: onEdit,
      title: LocalizedText(field.label, translate: false),
      subtitle: LocalizedText(
        '${translateUi(context, field.fieldType)} · ${translateUi(context, field.required ? 'Required' : 'Optional')}',
        translate: false,
      ),
      trailing: PopupMenuButton<VoidCallback>(
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          if (moveUp != null)
            PopupMenuItem(value: moveUp, child: const Text('Move up')),
          if (moveDown != null)
            PopupMenuItem(value: moveDown, child: const Text('Move down')),
          PopupMenuItem(
            value: onDelete,
            child: const Text('Remove from this version'),
          ),
        ],
      ),
    ),
  );
}

class _FormFieldEditorSheet extends StatefulWidget {
  const _FormFieldEditorSheet({required this.field});

  final AgencyFormFieldDraft field;

  @override
  State<_FormFieldEditorSheet> createState() => _FormFieldEditorSheetState();
}

class _FormFieldEditorSheetState extends State<_FormFieldEditorSheet> {
  late final TextEditingController _label;
  late final TextEditingController _choices;
  late String _fieldType;
  late String _answerScope;
  late bool _required;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.field.label);
    final options = widget.field.options;
    _choices = TextEditingController(
      text: options is List ? options.join('\n') : '',
    );
    _fieldType = widget.field.fieldType;
    _answerScope = widget.field.answerScope;
    _required = widget.field.required;
  }

  @override
  void dispose() {
    _choices.dispose();
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: SafraSpacing.screen,
        vertical: SafraSpacing.section,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _label,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Question label'),
            ),
          ),
          const SizedBox(height: SafraSpacing.lg),
          DropdownButtonFormField<String>(
            initialValue: _fieldType,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Field type'),
            ),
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
                      (type) => DropdownMenuItem(
                        value: type,
                        child: LocalizedText(type),
                      ),
                    )
                    .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _fieldType = value);
            },
          ),
          const SizedBox(height: SafraSpacing.lg),
          DropdownButtonFormField<String>(
            initialValue: _answerScope,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Applies to'),
            ),
            items: const [
              DropdownMenuItem(
                value: 'participant',
                child: LocalizedText('Each participant'),
              ),
              DropdownMenuItem(
                value: 'booking',
                child: LocalizedText('Booking'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _answerScope = value);
            },
          ),
          if ((_fieldType == 'single_choice' ||
                  _fieldType == 'multiple_choice') &&
              widget.field.options is List &&
              (widget.field.options as List).every((v) => v is String))
            TextField(
              controller: _choices,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Choices (one per line)',
              ),
            ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const LocalizedText('Required'),
            value: _required,
            onChanged: (value) => setState(() => _required = value),
          ),
          const SizedBox(height: SafraSpacing.md),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              AgencyFormFieldDraft(
                fieldKey: widget.field.fieldKey,
                label: _label.text.trim().isEmpty
                    ? widget.field.label
                    : _label.text.trim(),
                fieldType: _fieldType,
                answerScope: _answerScope,
                required: _required,
                source: widget.field.source,
                options:
                    (_fieldType == 'single_choice' ||
                            _fieldType == 'multiple_choice') &&
                        widget.field.options is List &&
                        (widget.field.options as List).every((v) => v is String)
                    ? _choices.text
                          .split('\n')
                          .map((v) => v.trim())
                          .where((v) => v.isNotEmpty)
                          .toList()
                    : widget.field.options,
              ),
            ),
            child: const LocalizedText('Save question'),
          ),
        ],
      ),
    );
  }
}

String _message(Object error) =>
    error is ApiException ? error.message : error.toString();
String _titleCase(String value) {
  final words = value.replaceAll('_', ' ').split(' ');
  return words
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');
}
