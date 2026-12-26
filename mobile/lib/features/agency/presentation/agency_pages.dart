import '../../../l10n/translation_lookup.dart';
import '../../../l10n/ui_translation.dart';
import '../../../l10n/localized_text.dart';

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/widgets/profile_logout_button.dart';
import '../../../core/widgets/contact_actions.dart';
import '../../../core/widgets/language_setting_tile.dart';
import '../../../core/widgets/push_setting_tile.dart';
import '../../../core/widgets/safra_guide_tile.dart';
import '../../reminders/reminder_settings_page.dart';
import '../../../l10n/l10n.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_theme.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/feedback/async_state_widgets.dart';
import '../../../core/widgets/safra_status_badge.dart';
import '../../../core/widgets/safra_surface_card.dart';
import '../../../core/widgets/last_synced_label.dart';
import '../../../providers/offline_cache_providers.dart';
import '../../../providers/trip_providers.dart';
import '../../../providers/api_providers.dart';
import '../../../app/startup_splash.dart';
import '../../../data/models/registration_models.dart';
import '../../booking_form/registration_contact_question.dart';
import '../../booking_form/registration_question_control.dart';
import '../../notifications/notifications_page.dart';
import '../../profile/profile_avatar.dart';
import '../../profile/profile_photo_editor.dart';
import '../../profile/traveler_contact_fields.dart'
    show displayAlgerianPhone, normalizedAlgerianPhone;
import '../../../data/models/reservation_models.dart';
import '../agency_catalogs.dart';
import '../agency_models.dart';
import '../agency_provider.dart';
import '../agency_repository.dart';
import '../pricing/pricing_entry.dart';
import '../pricing/pricing_models.dart';
import 'agency_design.dart';
import 'agency_cover_selection.dart';
import 'agency_editor_exit.dart';
import 'agency_participant_avatar.dart';
import 'agency_expedition_preview.dart';
import 'agency_forms.dart';
import 'agency_widgets.dart';
import 'agency_verification_card.dart';
import 'attachment_opener.dart';

export 'agency_expedition_page.dart' show AgencyTripManagementPage;
export 'agency_expedition_preview.dart' show AgencyExpeditionPreviewPage;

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
              loading: () => const SizedBox(
                height: 96,
                child: Center(child: LinearProgressIndicator()),
              ),
              error: (error, _) => SafraErrorCard(
                message: _message(error),
                onRetry: () => ref.invalidate(agencyProfileProvider),
              ),
              data: (value) => _ProfileSummary(profile: value),
            ),
            const LastSyncedLabel(
              scope: CacheScopeKey(
                'agency_trips',
                AgencyRepository.tripListScope,
              ),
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
            const PricingCalculatorEntry(),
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
            const SizedBox(height: SafraSpacing.md),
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
                          showCheckmark: false,
                          shape: const StadiumBorder(),
                          selectedColor: SafraColors.primary,
                          backgroundColor: SafraColors.surface,
                          side: BorderSide(
                            color: _filter == filter
                                ? SafraColors.primary
                                : SafraColors.line,
                          ),
                          labelStyle: TextStyle(
                            color: _filter == filter
                                ? SafraColors.surface
                                : SafraColors.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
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
  const AgencyTripEditorPage({this.tripId, this.pricingSeed, super.key});

  final String? tripId;
  final PricingDraftSeed? pricingSeed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = tripId;
    if (id == null) return _TripEditorBody(pricingSeed: pricingSeed);

    final loaded = ref.watch(agencyTripProvider(id));
    return loaded.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => Scaffold(
        appBar: AgencyTopBar(
          title: 'Trip Logistics & Inclusions',
          fallbackPath: '/agency/trips/$id',
        ),
        bottomNavigationBar: AgencyBottomBar(currentIndex: 1),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AgencyTopBar(
          title: 'Trip Logistics & Inclusions',
          fallbackPath: '/agency/trips/$id',
        ),
        bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
        body: Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () => ref.invalidate(agencyTripsProvider),
          ),
        ),
      ),
      data: (trip) => trip.status == 'draft'
          ? _TripEditorBody(key: ValueKey(trip.id), trip: trip)
          : Scaffold(
              appBar: AgencyTopBar(
                title: 'Trip Logistics & Inclusions',
                fallbackPath: '/agency/trips/$id',
              ),
              bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
              body: AgencyExpeditionListing(trip: trip, showLogistics: true),
            ),
    );
  }
}

class _TripEditorBody extends ConsumerStatefulWidget {
  const _TripEditorBody({this.trip, this.pricingSeed, super.key});

  final AgencyTrip? trip;
  final PricingDraftSeed? pricingSeed;

  @override
  ConsumerState<_TripEditorBody> createState() => _TripEditorBodyState();
}

class _TripEditorBodyState extends ConsumerState<_TripEditorBody> {
  final _editor = GlobalKey<AgencyTripEditorFormState>();
  bool _dirty = false;
  bool _saving = false;
  bool _confirmingExit = false;
  String? _savedId;

  String get _returnPath {
    final id = widget.trip?.id;
    return id == null ? '/agency/trips' : '/agency/trips/$id';
  }

  Future<bool> _canLeave() async {
    if (_saving || _confirmingExit) return false;
    if (!_dirty) return true;
    _confirmingExit = true;
    try {
      return await confirmAgencyEditorExit(
        context,
        save: () => _editor.currentState!.save(),
      );
    } finally {
      _confirmingExit = false;
    }
  }

  Future<void> _back() async {
    if (await _canLeave() && mounted) {
      leaveAgencyTripChild(context, _returnPath);
    }
  }

  Future<void> _persist(AgencyTripFormData data) async {
    setState(() => _saving = true);
    try {
      final repository = ref.read(agencyRepositoryProvider);
      final trip = widget.trip;
      final saved = trip == null
          ? await repository.createTrip(data.toJson())
          : await repository.updateTrip(trip.id, data.toJson());
      if (!mounted) return;
      _savedId = saved.id;
      ref.invalidate(agencyTripsProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SafraFeedback.success(context.l10n.expeditionDraftSaved));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _afterSave() {
    final path = '/agency/trips/$_savedId';
    if (widget.trip == null) {
      if (context.canPop()) {
        context.pushReplacement(path);
      } else {
        context.go(path);
      }
    } else {
      leaveAgencyTripChild(context, path);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_dirty && !_saving,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: Scaffold(
      appBar: AgencyTopBar(
        title: widget.trip == null
            ? 'New Expedition'
            : 'Trip Logistics & Inclusions',
        onBack: _back,
      ),
      bottomNavigationBar: AgencyBottomBar(
        currentIndex: 1,
        canNavigate: _canLeave,
      ),
      body: AgencyTripEditorForm(
        key: _editor,
        trip: widget.trip,
        initialPrice: widget.pricingSeed?.price,
        initialCapacity: widget.pricingSeed?.capacity,
        onDirtyChanged: (dirty) => setState(() => _dirty = dirty),
        onSubmit: _persist,
        onSaved: _afterSave,
      ),
    ),
  );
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
            skipLoadingOnRefresh: true,
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (error, _) => [
              SafraErrorCard(
                message: _message(error),
                onRetry: () => ref.invalidate(agencyProfileProvider),
              ),
            ],
            data: (agency) => [
              AgencyCard(
                child: _ProfileIdentity(profile: agency, editablePhoto: true),
              ),
              const SizedBox(height: SafraSpacing.lg),
              OutlinedButton.icon(
                onPressed: () => context.push('/agency/profile/edit'),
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
                      ('Facebook', agency.facebookUrl),
                      ('Instagram', agency.instagramUrl),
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
              const SizedBox(height: SafraSpacing.section),
              if (agency.ownerName(Localizations.localeOf(context).languageCode)
                  case final ownerName?) ...[
                Text(
                  context.l10n.agencyOwnerDetails,
                  style: SafraTypography.sectionHeading,
                ),
                const SizedBox(height: SafraSpacing.sm),
                AgencyCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        ownerName,
                        style: SafraTypography.cardTitle,
                      ),
                      if (agency.ownerDateOfBirth != null) ...[
                        const SizedBox(height: SafraSpacing.xs),
                        Text(
                          MaterialLocalizations.of(context)
                              .formatMediumDate(agency.ownerDateOfBirth!),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: SafraSpacing.section),
              ],
              AgencyVerificationCard(profile: agency),
              const SizedBox(height: SafraSpacing.section),
              AgencyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.billingCurrentPlan,
                      style: SafraTypography.caption,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      agency.hasActivePro
                          ? context.l10n.billingPro
                          : context.l10n.billingSimple,
                      style: SafraTypography.cardTitle,
                    ),
                    if (agency.hasActivePro &&
                        agency.planExpiresAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.billingExpires(
                          MaterialLocalizations.of(context)
                              .formatShortDate(agency.planExpiresAt!.toLocal()),
                        ),
                        style: SafraTypography.caption,
                      ),
                    ],
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/agency/billing'),
                      icon: const Icon(Icons.workspace_premium_outlined),
                      label: Text(
                        agency.hasActivePro
                            ? context.l10n.billingManage
                            : context.l10n.billingUpgrade,
                      ),
                    ),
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
          const ReminderSettingsTile(),
          const SafraGuideTile(),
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
  late final TextEditingController _facebook;
  late final TextEditingController _instagram;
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
    _facebook = TextEditingController();
    _instagram = TextEditingController();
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
      _facebook,
      _instagram,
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
        fallbackPath: '/agency/profile',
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
            _facebook.text = value.facebookUrl ?? '';
            _instagram.text = value.instagramUrl ?? '';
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
                const SizedBox(height: SafraSpacing.lg),
                _field(
                  _facebook,
                  context.l10n.publicAgencyFacebookUrl,
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: SafraSpacing.lg),
                _field(
                  _instagram,
                  context.l10n.publicAgencyInstagramUrl,
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: SafraSpacing.section),
                OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () => Navigator.of(context).maybePop(),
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
      if (controller == _facebook || controller == _instagram) {
        if (text.isNotEmpty) {
          final uri = Uri.tryParse(text);
          final allowed = controller == _facebook
              ? {'facebook.com', 'www.facebook.com', 'm.facebook.com', 'fb.com'}
              : {'instagram.com', 'www.instagram.com'};
          if (uri?.scheme != 'https' || !allowed.contains(uri?.host)) {
            return context.l10n.publicAgencyInvalidSocialUrl;
          }
        }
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
        'facebook_url': _facebook.text.trim().isEmpty
            ? null
            : _facebook.text.trim(),
        'instagram_url': _instagram.text.trim().isEmpty
            ? null
            : _instagram.text.trim(),
      });
      if (mounted && ModalRoute.of(context)!.isCurrent) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.success('Profile updated'));
        Navigator.of(context).maybePop();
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
      appBar: const AgencyTopBar(title: 'Requests'),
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
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(agencyReservationsProvider(query));
              ref.invalidate(tripDetailsProvider(widget.tripId));
              try {
                await ref.read(agencyReservationsProvider(query).future);
              } catch (_) {
                // The provider displays the retry state.
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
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
                  const SafraEmptyCard(
                    message: 'No reservation requests found.',
                  )
                else
                  for (final reservation in filtered)
                    _ReservationCard(
                      reservation: reservation,
                      busy: mutation[reservation.id] == true,
                      onTap: () => context.push(
                        '/agency/reservations/${reservation.id}',
                      ),
                      onDecision: (decision) => _decide(reservation, decision),
                    ),
              ],
            ),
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
              item.tripTitle ?? 'Reservation request',
              style: SafraTypography.pageTitle,
            ),
            const SizedBox(height: SafraSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AgencyStatusBadge(status: item.status),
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
              Padding(
                padding: const EdgeInsets.only(bottom: SafraSpacing.sm),
                child: AgencyCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AgencyParticipantAvatar(
                            name: participant.fullName,
                            assetId: participant.isPrimary
                                ? item.primaryAvatarAssetId
                                : null,
                            radius: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                LocalizedText(
                                  participant.fullName,
                                  translate: false,
                                  style: SafraTypography.cardTitle,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  participant.isPrimary
                                      ? context.l10n.checkinPrimary
                                      : context.l10n.checkinCompanion(
                                          participant.order,
                                        ),
                                  style: SafraTypography.secondary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (participant.phone?.isNotEmpty == true) ...[
                        const SizedBox(height: 12),
                        Text(
                          displayAlgerianPhone(participant.phone),
                          style: SafraTypography.secondary,
                        ),
                      ],
                      for (final answer in item.answers.where(
                        (answer) =>
                            answer.participantOrder == participant.order,
                      ))
                        _RegistrationAnswerDetail(
                          answer: answer,
                          label: item.ageQuestionIds.contains(answer.fieldId)
                              ? context.l10n.registrationAge
                              : item.questionLabels[answer.fieldId] ??
                                    'Registration answer',
                        ),
                      if (contactPhoneE164(participant.phone) != null)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: ContactActions(
                            phone: participant.phone,
                            compact: true,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (item.answers.any((answer) => answer.participantOrder == null))
              AgencyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.registrationBookingQuestions,
                      style: SafraTypography.sectionHeading,
                    ),
                    for (final answer in item.answers.where(
                      (answer) => answer.participantOrder == null,
                    ))
                      _RegistrationAnswerDetail(
                        answer: answer,
                        label: item.ageQuestionIds.contains(answer.fieldId)
                            ? context.l10n.registrationAge
                            : item.questionLabels[answer.fieldId] ??
                                  'Registration answer',
                      ),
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

class _RegistrationAnswerDetail extends StatelessWidget {
  const _RegistrationAnswerDetail({required this.answer, required this.label});

  final ReservationAnswer answer;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: SafraSpacing.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: SafraTypography.secondary.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (answer.value != null) ...[
          const SizedBox(height: 3),
          Text(
            answer.value is List
                ? (answer.value as List).join(', ')
                : answer.value.toString(),
            style: SafraTypography.body,
          ),
        ],
        for (final file in answer.files) _AttachmentTile(file: file),
      ],
    ),
  );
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
    final capacity = ref
        .watch(agencyTripProvider(widget.tripId))
        .valueOrNull
        ?.capacity;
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
          return ListView.builder(
            padding: const EdgeInsets.all(SafraSpacing.screen),
            itemCount: 3 + (filtered.isEmpty ? 1 : filtered.length),
            itemBuilder: (context, index) {
              if (index == 0) {
                return Row(
                  children: [
                    Expanded(
                      child: LocalizedText(
                        '${items.length} Confirmed Travelers',
                        style: SafraTypography.sectionHeading,
                      ),
                    ),
                    Text(
                      capacity == null ? '—' : '${items.length} / $capacity',
                      textDirection: TextDirection.ltr,
                      style: SafraTypography.cardTitle,
                    ),
                  ],
                );
              }
              if (index == 1) return const SizedBox(height: SafraSpacing.md);
              if (index == 2) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: SafraSpacing.lg),
                  child: AgencySearchField(
                    hintText: translateUi(context, 'Search traveler name...'),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                );
              }
              if (filtered.isEmpty) {
                return const SafraEmptyCard(
                  message: 'No confirmed participants yet.',
                );
              }
              final participant = filtered[index - 3];
              return Padding(
                padding: const EdgeInsets.only(bottom: SafraSpacing.sm),
                child: AgencyCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          AgencyParticipantAvatar(
                            name: participant.fullName,
                            assetId: participant.avatarAssetId,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: LocalizedText(
                              participant.fullName,
                              translate: false,
                              style: SafraTypography.cardTitle,
                            ),
                          ),
                          const AgencyStatusBadge(status: 'confirmed'),
                        ],
                      ),
                      if (contactPhoneE164(participant.phone) != null)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: ContactActions(
                            phone: participant.phone,
                            compact: true,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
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
  bool _offerLocation = false;
  bool _initialized = false;
  String? _revision;
  bool _saving = false;
  bool _dirty = false;
  bool _confirmingExit = false;

  Future<bool> _canLeave() async {
    if (_saving || _confirmingExit) return false;
    if (!_dirty) return true;
    _confirmingExit = true;
    try {
      return await confirmAgencyEditorExit(context, save: () => _save());
    } finally {
      _confirmingExit = false;
    }
  }

  Future<void> _back() async {
    if (await _canLeave() && mounted) {
      leaveAgencyTripChild(context, '/agency/trips/${widget.tripId}');
    }
  }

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
    final pro =
        ref.watch(agencyProfileProvider).valueOrNull?.hasActivePro == true;
    final loaded = ref.watch(agencyFormProvider(widget.tripId));
    final savedForm = loaded.valueOrNull;
    if (!_initialized && savedForm != null) {
      _initialized = true;
      _revision = savedForm.revision;
      _title.text = savedForm.title;
      _instructions.text = savedForm.instructions ?? '';
      _offerLocation = savedForm.fields.any(
        (field) => field.fieldKey == locationOptInKey,
      );
      _fields.addAll(
        savedForm.fields
            .where((field) => field.fieldKey != locationOptInKey)
            .map(AgencyFormFieldDraft.fromModel),
      );
    }
    final page = Scaffold(
      appBar: AgencyTopBar(title: 'Form Builder', onBack: _back),
      bottomNavigationBar: AgencyBottomBar(
        currentIndex: 1,
        canNavigate: _canLeave,
      ),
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
                const SizedBox(height: SafraSpacing.lg),
                const _DefaultRegistrationQuestions(),
                if (pro) ...[
                  const SizedBox(height: SafraSpacing.md),
                  AgencyCard(
                    child: Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.l10n.liveOffer),
                        subtitle: Text(context.l10n.liveOfferHint),
                        value: _offerLocation,
                        onChanged: (value) =>
                            _change(() => _offerLocation = value),
                      ),
                    ),
                  ),
                ],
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
                Text(
                  context.l10n.registrationCustomQuestions,
                  style: SafraTypography.sectionHeading,
                ),
                const SizedBox(height: SafraSpacing.sm),
                if (_fields.isEmpty && !(pro && _offerLocation))
                  Text(
                    context.l10n.registrationCustomQuestionMinimum,
                    style: SafraTypography.secondary,
                  ),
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
                if (_fields.isNotEmpty || (pro && _offerLocation)) ...[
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
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: page,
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
      isDismissible: false,
      enableDrag: false,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: SafeArea(top: false, child: _FormFieldEditorSheet(field: field)),
      ),
    );
    if (edited != null && mounted) {
      _change(() => _fields[index] = edited);
    }
  }

  Future<bool> _save({bool publish = false}) async {
    if (_saving) return false;
    final includeLocation =
        _offerLocation &&
        ref.read(agencyProfileProvider).valueOrNull?.hasActivePro == true;
    if (_fields.isEmpty && !includeLocation) {
      ScaffoldMessenger.of(context).showSnackBar(
        SafraFeedback.warning(context.l10n.registrationCustomQuestionMinimum),
      );
      return false;
    }
    FocusScope.of(context).unfocus();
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
          'fields': [
            for (final entry in _fields.asMap().entries)
              entry.value.toJson(entry.key),
            if (includeLocation)
              {
                'field_key': locationOptInKey,
                'label': context.l10n.liveConsent,
                'field_type': 'single_choice',
                'answer_scope': 'booking',
                'is_required': false,
                'options_json': ['yes'],
                'sort_order': _fields.length,
              },
          ],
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
      if (!mounted) return false;
      ref.invalidate(agencyFormProvider(widget.tripId));
      ScaffoldMessenger.of(context).showSnackBar(
        SafraFeedback.success(
          publish ? 'Registration form published' : 'Registration form saved',
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _DefaultRegistrationQuestions extends StatelessWidget {
  const _DefaultRegistrationQuestions();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafraSurfaceCard(
      color: SafraColors.sage,
      padding: const EdgeInsets.all(SafraSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_outline, color: SafraColors.primary),
              const SizedBox(width: SafraSpacing.sm),
              Expanded(
                child: Text(
                  l10n.registrationDefaultQuestions,
                  style: SafraTypography.sectionHeading,
                ),
              ),
            ],
          ),
          const SizedBox(height: SafraSpacing.sm),
          Text(
            l10n.registrationDefaultQuestionsHelp,
            style: SafraTypography.secondary,
          ),
          for (final (label, status) in [
            (l10n.registrationPrimaryName, l10n.uiRequired),
            (l10n.registrationPrimaryPhone, l10n.uiOptional),
            (
              l10n.registrationCompanionName,
              l10n.registrationCompanionRequired,
            ),
          ]) ...[
            const SizedBox(height: SafraSpacing.md),
            Text(label, style: SafraTypography.cardTitle),
            Text(status, style: SafraTypography.secondary),
          ],
        ],
      ),
    );
  }
}

class AgencyFormPreviewPage extends ConsumerWidget {
  const AgencyFormPreviewPage({
    required this.tripId,
    required this.data,
    super.key,
  });

  final String tripId;
  final AgencyFormPreviewData data;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final active = data.fields.where((field) => field.source?.isActive ?? true);
    final booking = active.where((field) => field.answerScope == 'booking');
    final participants = active.where(
      (field) => field.answerScope == 'participant',
    );
    final trip = ref.watch(agencyTripProvider(tripId));
    return Scaffold(
      appBar: const AgencyTopBar(title: 'Form Preview'),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: ListView(
        padding: const EdgeInsets.all(SafraSpacing.screen),
        children: [
          Text(l10n.registrationPreviewHelp, style: SafraTypography.body),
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
          _PreviewContactField(
            question: RegistrationContactQuestion.primaryName,
          ),
          _PreviewContactField(
            question: RegistrationContactQuestion.primaryPhone,
          ),
          if (booking.isNotEmpty) ...[
            Text(
              l10n.registrationBookingQuestions,
              style: SafraTypography.cardTitle,
            ),
            const SizedBox(height: SafraSpacing.sm),
            for (final field in booking) _PreviewCustomQuestion(field: field),
          ],
          if (participants.isNotEmpty) ...[
            Text(
              l10n.registrationPrimaryQuestions,
              style: SafraTypography.cardTitle,
            ),
            const SizedBox(height: SafraSpacing.sm),
            for (final field in participants)
              _PreviewCustomQuestion(field: field),
          ],
          trip.when(
            data: (trip) {
              if (!trip.allowCompanions ||
                  trip.maxParticipantsPerReservation <= 1) {
                return const SizedBox.shrink();
              }
              return SafraSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.registrationCompanionPreview,
                      style: SafraTypography.sectionHeading,
                    ),
                    const SizedBox(height: SafraSpacing.sm),
                    Text(
                      l10n.registrationCompanionPreviewHelp,
                      style: SafraTypography.secondary,
                    ),
                    const SizedBox(height: SafraSpacing.lg),
                    const _PreviewContactField(
                      question: RegistrationContactQuestion.companionName,
                    ),
                    for (final field in participants)
                      _PreviewCustomQuestion(field: field),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => SafraErrorCard(
              message: _message(error),
              onRetry: () => ref.invalidate(agencyTripsProvider),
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
  }
}

class _PreviewContactField extends StatelessWidget {
  const _PreviewContactField({required this.question});

  final RegistrationContactQuestion question;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SafraSpacing.lg),
    child: TextFormField(
      decoration: question.decoration(context),
      keyboardType: question.keyboardType,
      readOnly: true,
      canRequestFocus: false,
    ),
  );
}

class _PreviewCustomQuestion extends StatelessWidget {
  const _PreviewCustomQuestion({required this.field});

  final AgencyFormFieldDraft field;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SafraSpacing.lg),
    child: RegistrationQuestionControl(
      label: field.label,
      fieldType: field.fieldType,
      isRequired: field.required,
      helpText: field.source?.helpText,
      placeholder: field.source?.placeholder,
      options: RegistrationFormField.decodeOptions(field.options),
      onChanged: (_) {},
    ),
  );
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
  const AgencyMediaPage({
    required this.tripId,
    this.returnToPreparation = false,
    super.key,
  });

  final String tripId;
  final bool returnToPreparation;

  @override
  ConsumerState<AgencyMediaPage> createState() => _AgencyMediaPageState();
}

class _AgencyMediaPageState extends ConsumerState<AgencyMediaPage> {
  double? _progress;
  bool _busy = false;
  String? _filename;
  String? _mime;
  Uint8List? _bytes;
  bool _confirmingExit = false;

  Future<void> _back() async {
    if (_busy || _confirmingExit) return;
    if (_bytes != null) {
      _confirmingExit = true;
      final leave = await confirmAgencyEditorExit(
        context,
        save: () =>
            _upload(ref.read(agencyCoverProvider(widget.tripId)).valueOrNull),
      );
      _confirmingExit = false;
      if (!leave) return;
    }
    if (mounted) _leave();
  }

  void _leave() {
    final tripPath = '/agency/trips/${widget.tripId}';
    leaveAgencyTripChild(
      context,
      widget.returnToPreparation ? tripPath : '$tripPath/edit',
    );
  }

  @override
  Widget build(BuildContext context) {
    final cover = ref.watch(agencyCoverProvider(widget.tripId));
    final page = Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: _back),
        title: widget.returnToPreparation
            ? Text(context.l10n.expeditionCoverImageTitle)
            : const LocalizedText('Trip media'),
      ),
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
                    onPressed: _busy
                        ? null
                        : () async {
                            if (await _upload(saved) &&
                                mounted &&
                                widget.returnToPreparation) {
                              _leave();
                            }
                          },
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
    return PopScope(
      canPop: !_busy && _bytes == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: page,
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
      final file = await AgencyCoverSelection.pick();
      if (file == null || !mounted) return;
      setState(() {
        _filename = file.filename;
        _bytes = file.bytes;
        _mime = file.mimeType;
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

  Future<bool> _upload(AgencyTripCover? saved) async {
    if (_busy || _bytes == null) return false;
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
      if (!mounted) return false;
      setState(_clearSelection);
      ref.invalidate(agencyCoverProvider(widget.tripId));
      ref.invalidate(tripDetailsProvider(widget.tripId));
      ref.invalidate(exploreTripsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Cover image uploaded'));
      return true;
    } catch (error) {
      if (!mounted) return false;
      ref.invalidate(agencyCoverProvider(widget.tripId));
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.error(_message(error)));
      return false;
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
      if (item.notificationType == 'agency_plan_expired') {
        context.push('/agency/billing');
      } else if (item.relatedReservationId != null) {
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
  Widget build(BuildContext context) {
    final city = profile.city?.trim();
    final verified = profile.verificationStatus == 'verified';
    return Material(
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
        child: InkWell(
          onTap: () => context.push('/agency/profile'),
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              for (final diameter in [104.0, 140.0, 176.0])
                PositionedDirectional(
                  end: -diameter / 2,
                  top: -diameter / 2,
                  child: Container(
                    width: diameter,
                    height: diameter,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x30ffffff)),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                child: Row(
                  children: [
                    ProfileAvatar(
                      radius: 24,
                      assetId: profile.logoAssetId,
                      fallback: const Icon(Icons.business_outlined),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LocalizedText(
                            'Good morning, ${profile.name}',
                            style: SafraTypography.sectionHeading.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            city == null || city.isEmpty
                                ? translateUi(context, 'Algeria')
                                : city,
                            style: SafraTypography.secondary.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(
                                verified
                                    ? Icons.verified_rounded
                                    : Icons.shield_outlined,
                                color: verified
                                    ? SafraColors.goldenYellow
                                    : SafraColors.sage,
                                size: 15,
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  localizedStatus(
                                    context,
                                    profile.verificationStatus,
                                  ),
                                  style: SafraTypography.caption.copyWith(
                                    color: SafraColors.sage,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.white),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
    ],
  );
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
  const _ProfileIdentity({required this.profile, this.editablePhoto = false});
  final AgencyProfile profile;
  final bool editablePhoto;
  @override
  Widget build(BuildContext context) {
    final fallback = LocalizedText(
      profile.name.isEmpty ? 'A' : profile.name[0].toUpperCase(),
      style: SafraTypography.sectionHeading,
    );
    final details = Column(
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
    );
    if (editablePhoto) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfilePhotoEditor(
            agency: true,
            assetId: profile.logoAssetId,
            radius: 30,
            fallback: fallback,
          ),
          const SizedBox(height: SafraSpacing.md),
          details,
        ],
      );
    }
    return Row(
      children: [
        ProfileAvatar(
          radius: 30,
          assetId: profile.logoAssetId,
          fallback: fallback,
        ),
        const SizedBox(width: SafraSpacing.md),
        Expanded(child: details),
      ],
    );
  }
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
  late final String _initialChoices;
  late String _fieldType;
  late String _answerScope;
  late bool _required;
  bool _confirmingExit = false;

  bool get _dirty =>
      _label.text != widget.field.label ||
      _choices.text != _initialChoices ||
      _fieldType != widget.field.fieldType ||
      _answerScope != widget.field.answerScope ||
      _required != widget.field.required;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.field.label);
    final options = widget.field.options;
    _initialChoices = options is List ? options.join('\n') : '';
    _choices = TextEditingController(text: _initialChoices);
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
    final editor = SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: SafraSpacing.screen,
        vertical: SafraSpacing.section,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _label,
            onChanged: (_) => setState(() {}),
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
              onChanged: (_) => setState(() {}),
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
            onPressed: () => Navigator.pop(context, _editedField()),
            child: const LocalizedText('Save question'),
          ),
          TextButton(onPressed: _close, child: const LocalizedText('Cancel')),
        ],
      ),
    );
    return PopScope<AgencyFormFieldDraft>(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: editor,
    );
  }

  Future<void> _close() async {
    if (_confirmingExit) return;
    AgencyFormFieldDraft? result;
    if (_dirty) {
      _confirmingExit = true;
      final leave = await confirmAgencyEditorExit(
        context,
        save: () async {
          result = _editedField();
          return true;
        },
      );
      _confirmingExit = false;
      if (!leave) return;
    }
    if (mounted) Navigator.pop(context, result);
  }

  AgencyFormFieldDraft _editedField() => AgencyFormFieldDraft(
    fieldKey: widget.field.fieldKey,
    label: _label.text.trim().isEmpty ? widget.field.label : _label.text.trim(),
    fieldType: _fieldType,
    answerScope: _answerScope,
    required: _required,
    source: widget.field.source,
    options:
        (_fieldType == 'single_choice' || _fieldType == 'multiple_choice') &&
            widget.field.options is List &&
            (widget.field.options as List).every((v) => v is String)
        ? _choices.text
              .split('\n')
              .map((v) => v.trim())
              .where((v) => v.isNotEmpty)
              .toList()
        : widget.field.options,
  );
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
