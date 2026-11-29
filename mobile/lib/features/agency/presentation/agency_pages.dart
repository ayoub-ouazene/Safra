import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/session_gate.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/feedback/async_state_widgets.dart';
import '../agency_catalogs.dart';
import '../agency_models.dart';
import '../agency_provider.dart';
import 'agency_design.dart';
import 'agency_forms.dart';
import 'agency_widgets.dart';

class AgencyDashboardPage extends ConsumerWidget {
  const AgencyDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(agencyProfileProvider);
    final trips = ref.watch(agencyTripsProvider);
    final recentReservations = ref.watch(agencyRecentReservationsProvider);
    return Scaffold(
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Agency Portal',
          showBack: false,
          actions: [
            Padding(
              padding: EdgeInsets.only(right: 4),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: SafraColors.sage,
                child: Icon(Icons.business_outlined, size: 19),
              ),
            ),
          ],
          centerTitle: false,
        ),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 0),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(agencyProfileProvider);
          ref.invalidate(agencyTripsProvider);
          await Future.wait([
            ref.read(agencyProfileProvider.future),
            ref.read(agencyTripsProvider.future),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AgencyDesign.pagePadding.copyWith(bottom: 32),
          children: [
            profile.when(
              loading: () => Text(
                'Good morning',
                style: SafraTypography.pageTitle.copyWith(fontSize: 22),
              ),
              error: (_, _) => Text(
                'Good morning',
                style: SafraTypography.pageTitle.copyWith(fontSize: 22),
              ),
              data: (value) => Text(
                'Good morning, ${value.name}',
                style: SafraTypography.pageTitle.copyWith(fontSize: 22),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Here is what is happening with your expeditions.',
              style: SafraTypography.secondary.copyWith(
                color: AgencyDesign.muted,
              ),
            ),
            const SizedBox(height: SafraSpacing.lg),
            profile.when(
              loading: () => const LinearProgressIndicator(),
              error: (error, _) => SafraErrorCard(
                message: _message(error),
                onRetry: () => ref.invalidate(agencyProfileProvider),
              ),
              data: (value) => _ProfileSummary(profile: value),
            ),
            const SizedBox(height: SafraSpacing.section),
            trips.when(
              loading: () => const _DashboardLoading(),
              error: (error, _) => SafraErrorCard(
                message: _message(error),
                onRetry: () => ref.invalidate(agencyTripsProvider),
              ),
              data: (items) => _DashboardTrips(
                trips: items,
                pendingRequests: recentReservations.maybeWhen(
                  data: (reservations) => reservations
                      .where((item) => item.status == 'pending_review')
                      .length,
                  orElse: () => 0,
                ),
                confirmedSeats: recentReservations.maybeWhen(
                  data: (reservations) => reservations
                      .where((item) => item.status == 'confirmed')
                      .fold(0, (total, item) => total + item.seatCount),
                  orElse: () => 0,
                ),
              ),
            ),
            const SizedBox(height: SafraSpacing.section),
            AgencyCard(
              color: SafraColors.paleYellow,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: SafraColors.goldenYellow,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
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
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'My Expeditions',
          showBack: true,
          actions: [],
          centerTitle: true,
        ),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/agency/trips/new'),
        backgroundColor: AgencyDesign.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Create New Expedition'),
      ),
      body: trips.when(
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
              Text(
                'Find and manage your expeditions',
                style: SafraTypography.secondary.copyWith(
                  color: AgencyDesign.muted,
                ),
              ),
              const SizedBox(height: SafraSpacing.sm),
              AgencySearchField(
                hintText: 'Search trips',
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
                          label: Text(
                            filter == 'all' ? 'All' : _titleCase(filter),
                          ),
                          selected: _filter == filter,
                          selectedColor: SafraColors.sage,
                          backgroundColor: SafraColors.surface,
                          side: const BorderSide(color: SafraColors.line),
                          labelStyle: TextStyle(
                            color: _filter == filter
                                ? SafraColors.primary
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
                          label: const Text('Create trip'),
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
        appBar: const PreferredSize(
          preferredSize: Size.fromHeight(66),
          child: AgencyTopBar(
            title: 'Edit trip',
            showBack: true,
            actions: [],
            centerTitle: true,
          ),
        ),
        bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
        body: trip.when(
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
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'New Expedition (1/3)',
          showBack: true,
          actions: [],
          centerTitle: true,
        ),
      ),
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
          ref.invalidate(agencyTripsProvider);
          if (context.mounted) context.go('/agency/trips/${saved.id}');
        } on ApiException catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(error.message)));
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
    return Scaffold(
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Manage Expedition',
          showBack: true,
          actions: [],
          centerTitle: true,
        ),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: trip.when(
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
                label: const Text('Publish trip'),
              )
            else if (value.status == 'published')
              OutlinedButton.icon(
                onPressed: () => _cancel(context, ref, value),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancel trip'),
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
      ref.invalidate(agencyTripProvider(trip.id));
      ref.invalidate(agencyTripsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Trip published')));
        context.go('/agency/trips/${published.id}');
      }
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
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
            title: const Text('Cancel trip?'),
            content: const Text('Confirmed travelers will be notified.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep trip'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Cancel trip'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    try {
      await ref.read(agencyRepositoryProvider).cancelTrip(trip.id);
      ref.invalidate(agencyTripProvider(trip.id));
      ref.invalidate(agencyTripsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Trip cancelled')));
      }
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }
}

class AgencyProfilePage extends ConsumerStatefulWidget {
  const AgencyProfilePage({super.key});

  @override
  ConsumerState<AgencyProfilePage> createState() => _AgencyProfilePageState();
}

class _AgencyProfilePageState extends ConsumerState<AgencyProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _city;
  late final TextEditingController _address;
  late final TextEditingController _description;
  late final TextEditingController _website;
  String? _wilaya;
  bool _initialized = false;
  bool _saving = false;
  List<AgencyCatalogOption> _wilayas = const [];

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
    loadWilayas().then((items) {
      if (mounted) setState(() => _wilayas = items);
    });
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
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Agency Settings',
          showBack: true,
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await ref.read(authRepositoryProvider).logout();
                } catch (_) {
                  if (messenger.mounted) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Could not complete sign-out. Check your connection.',
                        ),
                      ),
                    );
                  }
                }
              },
            ),
          ],
          centerTitle: true,
        ),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 3),
      body: profile.when(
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
            _name.text = value.name;
            _email.text = value.email ?? '';
            _phone.text = value.phone;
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
                _field(_phone, 'Contact phone', enabled: false),
                const SizedBox(height: SafraSpacing.lg),
                if (_wilayas.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: _wilayas.any((item) => item.code == _wilaya)
                        ? _wilaya
                        : null,
                    decoration: const InputDecoration(labelText: 'Wilaya'),
                    items: _wilayas
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.code,
                            child: Text('${item.code} · ${item.label}'),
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
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save changes'),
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
    bool enabled = true,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) => TextFormField(
    controller: controller,
    enabled: enabled,
    maxLines: maxLines,
    keyboardType: keyboardType,
    decoration: InputDecoration(labelText: label),
    validator: requiredField
        ? (value) =>
              value == null || value.trim().isEmpty ? 'Enter $label' : null
        : null,
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(agencyRepositoryProvider).updateProfile({
        'agency_name': _name.text.trim(),
        'contact_email': _email.text.trim().isEmpty ? null : _email.text.trim(),
        'wilaya_code': _wilaya,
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
      ref.invalidate(agencyProfileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated')));
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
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
    final mutation = ref.watch(agencyReservationMutationProvider);
    return Scaffold(
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Requests',
          showBack: true,
          actions: [],
          centerTitle: true,
        ),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: reservations.when(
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
                    item.referenceCode.toLowerCase().contains(
                      _search.toLowerCase(),
                    ),
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.all(SafraSpacing.screen),
            children: [
              Text(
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
                  Text('Capacity remaining', style: SafraTypography.secondary),
                  const Spacer(),
                  Text('—', style: SafraTypography.cardTitle),
                ],
              ),
              const SizedBox(height: SafraSpacing.md),
              AgencySearchField(
                hintText: 'Search traveler name…',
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
                      'rejected',
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: SafraSpacing.sm,
                        ),
                        child: ChoiceChip(
                          label: Text(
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
    try {
      await ref
          .read(agencyReservationMutationProvider.notifier)
          .decide(widget.tripId, reservation.id, decision);
      ref.invalidate(
        agencyReservationsProvider(
          AgencyReservationQuery(widget.tripId, _status),
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Reservation ${decision == 'confirm' ? 'confirmed' : 'rejected'}',
            ),
          ),
        );
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      final suffix = error.code == 'INSUFFICIENT_CAPACITY'
          ? ' There is not enough capacity for this request.'
          : '';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${error.message}$suffix')));
    }
  }
}

class AgencyReservationDetailPage extends ConsumerWidget {
  const AgencyReservationDetailPage({required this.reservationId, super.key});
  final String reservationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservation = ref.watch(agencyReservationProvider(reservationId));
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Request #$reservationId',
          showBack: true,
          actions: const [],
          centerTitle: true,
        ),
      ),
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
            Text(
              item.participants.isEmpty
                  ? (item.tripTitle ?? 'Reservation request')
                  : item.participants.first.fullName,
              style: SafraTypography.pageTitle,
            ),
            const SizedBox(height: SafraSpacing.sm),
            Row(
              children: [
                Text(item.referenceCode, style: SafraTypography.secondary),
                const Spacer(),
                AgencyStatusBadge(status: item.status),
              ],
            ),
            const SizedBox(height: SafraSpacing.section),
            Text(
              '${item.seatCount} spot(s)',
              style: SafraTypography.sectionHeading,
            ),
            if (item.participants.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: SafraSpacing.xs),
                child: Text(
                  'Traveler request',
                  style: SafraTypography.secondary,
                ),
              ),
            const SizedBox(height: SafraSpacing.lg),
            for (final participant in item.participants)
              Card(
                elevation: 0,
                child: ListTile(
                  leading: CircleAvatar(child: Text('${participant.order}')),
                  title: Text(participant.fullName),
                  subtitle: Text(
                    [
                      participant.phone,
                      participant.email,
                    ].whereType<String>().join(' · '),
                  ),
                ),
              ),
            if (item.nextAction != null) ...[
              const SizedBox(height: SafraSpacing.lg),
              Text(item.nextAction!, style: SafraTypography.secondary),
            ],
            if (item.status == 'pending_review') ...[
              const SizedBox(height: SafraSpacing.section),
              FilledButton(
                onPressed: () => _decide(context, ref, item, 'confirm'),
                child: Text('Approve request (${item.seatCount} spots)'),
              ),
              const SizedBox(height: SafraSpacing.sm),
              OutlinedButton(
                onPressed: () => _decide(context, ref, item, 'reject'),
                child: const Text('Reject with reason'),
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
    final reason = decision == 'reject' ? await _reasonDialog(context) : null;
    if (decision == 'reject' && reason == null) return;
    try {
      await ref
          .read(agencyRepositoryProvider)
          .decideReservation(item.id, decision, reason: reason);
      ref.invalidate(agencyReservationProvider(item.id));
      ref.invalidate(agencyRecentReservationsProvider);
      ref.invalidate(agencyTripsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Request updated')));
      }
    } on ApiException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<String?> _reasonDialog(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reason for rejection'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Optional reason'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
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
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Participants Roster',
          showBack: true,
          actions: [],
          centerTitle: true,
        ),
      ),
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
                    child: Text(
                      '${items.length} Confirmed Travelers',
                      style: SafraTypography.sectionHeading,
                    ),
                  ),
                  Text('Capacity', style: SafraTypography.secondary),
                ],
              ),
              const SizedBox(height: SafraSpacing.md),
              AgencySearchField(
                hintText: 'Search traveler name...',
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
                          backgroundColor: SafraColors.sage,
                          foregroundColor: SafraColors.primary,
                          child: Text('${participant.order}'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                participant.fullName,
                                style: SafraTypography.cardTitle,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${participant.referenceCode} · ${participant.phone ?? 'No phone'}',
                                style: SafraTypography.secondary,
                              ),
                            ],
                          ),
                        ),
                        const AgencyStatusPill(
                          label: 'Confirmed',
                          tone: AgencyStatusTone.success,
                        ),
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
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Waiting List Queue',
          showBack: true,
          actions: [],
          centerTitle: true,
        ),
      ),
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
                  color: AgencyDesign.primary,
                ),
                const SizedBox(width: 8),
                Text('Available places', style: SafraTypography.secondary),
                const Spacer(),
                Text('—', style: SafraTypography.sectionHeading),
              ],
            ),
            const SizedBox(height: SafraSpacing.sm),
            Text(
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
                          backgroundColor: SafraColors.sage,
                          foregroundColor: SafraColors.primary,
                          child: Text('${index + 1}'),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                items[index].referenceCode,
                                style: SafraTypography.cardTitle,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${items[index].seatCount} spot(s) · Waiting queue',
                                style: SafraTypography.secondary,
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: null,
                          child: const Text('Offer seat'),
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
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(agencyFormProvider(widget.tripId));
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Form Builder',
          showBack: true,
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
              child: const Text('Preview'),
            ),
          ],
          centerTitle: true,
        ),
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
          if (!_initialized) {
            _initialized = true;
            _title.text = form.title;
            _instructions.text = form.instructions ?? '';
            _fields.addAll(form.fields.map(AgencyFormFieldDraft.fromModel));
          }
          return ListView(
            padding: const EdgeInsets.all(SafraSpacing.screen),
            children: [
              Text(
                'Registration Questions',
                style: SafraTypography.pageTitle.copyWith(fontSize: 22),
              ),
              const SizedBox(height: SafraSpacing.sm),
              Text(
                'Configure required and optional traveler fields.',
                style: SafraTypography.body,
              ),
              const SizedBox(height: SafraSpacing.section),
              TextField(
                controller: _title,
                decoration: const InputDecoration(labelText: 'Form title'),
              ),
              const SizedBox(height: SafraSpacing.lg),
              TextField(
                controller: _instructions,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Instructions'),
              ),
              const SizedBox(height: SafraSpacing.section),
              for (var index = 0; index < _fields.length; index++)
                _FormFieldCard(
                  field: _fields[index],
                  onEdit: () => _editField(index),
                  onDelete: () => setState(() => _fields.removeAt(index)),
                ),
              const SizedBox(height: SafraSpacing.md),
              OutlinedButton.icon(
                onPressed: _addField,
                icon: const Icon(Icons.add),
                label: const Text('Add question field'),
              ),
              const SizedBox(height: SafraSpacing.section),
              if (form.versionStatus != 'published')
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save registration form'),
                ),
              if (form.versionStatus == 'draft') ...[
                const SizedBox(height: SafraSpacing.sm),
                OutlinedButton(
                  onPressed: _saving ? null : _publish,
                  child: const Text('Publish registration form'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _addField() => setState(
    () => _fields.add(
      AgencyFormFieldDraft(
        fieldKey: 'question_${_fields.length + 1}',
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
      builder: (context) => _FormFieldEditorSheet(field: field),
    );
    if (edited != null && mounted) {
      setState(() => _fields[index] = edited);
    }
  }

  Future<void> _publish() async {
    setState(() => _saving = true);
    try {
      await ref.read(agencyRepositoryProvider).publishForm(widget.tripId);
      ref.invalidate(agencyFormProvider(widget.tripId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration form published')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (_fields.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one question.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(agencyRepositoryProvider).saveFormDraft(widget.tripId, {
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
      ref.invalidate(agencyFormProvider(widget.tripId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Registration form saved')),
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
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
    appBar: const PreferredSize(
      preferredSize: Size.fromHeight(66),
      child: AgencyTopBar(
        title: 'Form Preview',
        showBack: true,
        actions: [],
        centerTitle: true,
      ),
    ),
    bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
    body: ListView(
      padding: const EdgeInsets.all(SafraSpacing.screen),
      children: [
        Text('Traveler View Simulator', style: SafraTypography.pageTitle),
        const SizedBox(height: SafraSpacing.sm),
        Text(
          'This is how travelers will see and fill out the form.',
          style: SafraTypography.body,
        ),
        const SizedBox(height: SafraSpacing.section),
        Text(data.title, style: SafraTypography.sectionHeading),
        if (data.instructions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: SafraSpacing.sm),
            child: Text(data.instructions, style: SafraTypography.secondary),
          ),
        const SizedBox(height: SafraSpacing.section),
        for (final field in data.fields)
          Padding(
            padding: const EdgeInsets.only(bottom: SafraSpacing.lg),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: '${field.label}${field.required ? ' *' : ''}',
              ),
              child: Text(_fieldHint(field.fieldType)),
            ),
          ),
        const SizedBox(height: SafraSpacing.lg),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Edit form questions'),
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
    appBar: const PreferredSize(
      preferredSize: Size.fromHeight(66),
      child: AgencyTopBar(
        title: 'Broadcast Announcement',
        showBack: true,
        actions: [],
        centerTitle: true,
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(SafraSpacing.screen),
      children: [
        Text('Message to accepted travelers', style: SafraTypography.pageTitle),
        const SizedBox(height: SafraSpacing.sm),
        AgencyCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(Icons.map_outlined, color: SafraColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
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
          decoration: const InputDecoration(labelText: 'Announcement title'),
        ),
        const SizedBox(height: SafraSpacing.lg),
        TextField(
          controller: _body,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Message to accepted travelers',
          ),
        ),
        const SizedBox(height: SafraSpacing.md),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Mark as urgent'),
          subtitle: const Text(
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
              : const Text('Publish announcement'),
        ),
      ],
    ),
  );
  Future<void> _publish() async {
    if (_title.text.trim().isEmpty || _body.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a title and message.')),
      );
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
      ref.invalidate(agencyAnnouncementsProvider(widget.tripId));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Announcement published')));
        context.pop();
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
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
  bool _uploading = false;
  String? _filename;
  Uint8List? _previewBytes;
  String? _imageUrl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip media')),
      body: Padding(
        padding: const EdgeInsets.all(SafraSpacing.screen),
        child: ListView(
          children: [
            Text('Public cover image', style: SafraTypography.pageTitle),
            const SizedBox(height: SafraSpacing.sm),
            const Text(
              'Upload one public cover image. The backend stores only Cloudinary metadata.',
            ),
            const SizedBox(height: SafraSpacing.section),
            if (_previewBytes != null)
              ClipRRect(
                borderRadius: SafraShapes.cardRadius,
                child: Image.memory(
                  _previewBytes!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            if (_imageUrl != null)
              Padding(
                padding: const EdgeInsets.only(top: SafraSpacing.sm),
                child: Image.network(
                  _imageUrl!,
                  height: 180,
                  fit: BoxFit.cover,
                ),
              ),
            if (_filename != null)
              Text(_filename!, style: SafraTypography.body),
            if (_progress != null) ...[
              const SizedBox(height: SafraSpacing.lg),
              LinearProgressIndicator(value: _progress),
            ],
            const SizedBox(height: SafraSpacing.section),
            FilledButton.icon(
              onPressed: _uploading ? null : _pick,
              icon: const Icon(Icons.upload_file),
              label: Text(_uploading ? 'Uploading…' : 'Choose image'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pick() async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final file = result?.files.single;
    final bytes = file?.bytes;
    if (file == null || bytes == null) return;
    final extension = file.extension?.toLowerCase();
    final mime = extension == 'png'
        ? 'image/png'
        : extension == 'webp'
        ? 'image/webp'
        : 'image/jpeg';
    setState(() {
      _uploading = true;
      _progress = 0;
      _filename = file.name;
      _previewBytes = bytes;
      _imageUrl = null;
    });
    try {
      final repository = ref.read(agencyRepositoryProvider);
      final uploaded = await repository.uploadTripImage(
        widget.tripId,
        bytes,
        file.name,
        mime,
        isCover: true,
        onSendProgress: (sent, total) {
          if (mounted && total > 0) {
            setState(() => _progress = sent / total);
          }
        },
      );
      if (mounted) setState(() => _imageUrl = uploaded.url);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Cover image uploaded')));
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }
}

class AgencyAlertsPage extends ConsumerWidget {
  const AgencyAlertsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(agencyNotificationsProvider);
    return Scaffold(
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(66),
        child: AgencyTopBar(
          title: 'Alerts',
          showBack: true,
          actions: [],
          centerTitle: true,
        ),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 2),
      body: notifications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: _message(error),
            onRetry: () => ref.invalidate(agencyNotificationsProvider),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(SafraSpacing.screen),
              child: SafraEmptyCard(message: 'No alerts yet.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(SafraSpacing.screen),
            itemCount: items.length,
            separatorBuilder: (_, index) =>
                const SizedBox(height: SafraSpacing.sm),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                elevation: 0,
                child: ListTile(
                  leading: Icon(
                    item.readAt == null
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_none,
                    color: item.readAt == null
                        ? SafraColors.primary
                        : SafraColors.muted,
                  ),
                  title: Text(item.title),
                  subtitle: Text(item.body),
                  onTap: item.readAt == null
                      ? () async {
                          try {
                            await ref
                                .read(agencyRepositoryProvider)
                                .markNotificationRead(item.id);
                            ref.invalidate(agencyNotificationsProvider);
                          } on ApiException catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.message)),
                              );
                            }
                          }
                        }
                      : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class AgencyBottomNavigation extends StatelessWidget {
  const AgencyBottomNavigation({required this.currentIndex, super.key});
  final int currentIndex;
  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: currentIndex,
    onDestinationSelected: (index) {
      switch (index) {
        case 0:
          context.go('/agency');
        case 1:
          context.go('/agency/trips');
        case 2:
          context.go('/agency/alerts');
        case 3:
          context.go('/agency/profile');
      }
    },
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home),
        label: 'Home',
      ),
      NavigationDestination(
        icon: Icon(Icons.explore_outlined),
        selectedIcon: Icon(Icons.explore),
        label: 'Trips',
      ),
      NavigationDestination(
        icon: Icon(Icons.notifications_none),
        selectedIcon: Icon(Icons.notifications),
        label: 'Alerts',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person),
        label: 'Profile',
      ),
    ],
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
        child: Text(profile.name.isEmpty ? 'A' : profile.name[0].toUpperCase()),
      ),
      title: Text(profile.name, style: SafraTypography.cardTitle),
      subtitle: Text(
        '${profile.city ?? 'Algeria'} · ${_titleCase(profile.verificationStatus)}',
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class _DashboardTrips extends StatelessWidget {
  const _DashboardTrips({
    required this.trips,
    required this.pendingRequests,
    required this.confirmedSeats,
  });

  final List<AgencyTrip> trips;
  final int pendingRequests;
  final int confirmedSeats;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AgencySectionHeading(
        title: 'Active Trips',
        action: TextButton(
          onPressed: () => context.go('/agency/trips'),
          child: const Text('View all'),
        ),
      ),
      const SizedBox(height: SafraSpacing.sm),
      if (trips.isEmpty)
        SafraEmptyCard(
          message: 'No trips yet.',
          action: FilledButton.icon(
            onPressed: () => context.push('/agency/trips/new'),
            icon: const Icon(Icons.add),
            label: const Text('Create new trip'),
          ),
        )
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
      Row(
        children: [
          AgencyMetricCard(
            label: 'Active trips',
            value:
                '${trips.where((trip) => trip.status == 'published').length}',
            icon: Icons.map_outlined,
          ),
          const SizedBox(width: SafraSpacing.sm),
          AgencyMetricCard(
            label: 'Requests',
            value: '$pendingRequests',
            icon: Icons.inbox_outlined,
          ),
          const SizedBox(width: SafraSpacing.sm),
          AgencyMetricCard(
            label: 'Confirmed',
            value: '$confirmedSeats',
            icon: Icons.people_outline,
          ),
        ],
      ),
      const SizedBox(height: SafraSpacing.md),
      AgencyCard(
        color: SafraColors.paleYellow,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.campaign_outlined,
              color: SafraColors.goldenYellow,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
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
                child: Text(trip.title, style: SafraTypography.cardTitle),
              ),
              AgencyStatusPill(
                label: _titleCase(trip.status),
                tone: trip.status == 'published'
                    ? AgencyStatusTone.success
                    : AgencyStatusTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_shortDate(trip.startsAt)} – ${_shortDate(trip.endsAt)} · $durationLabel',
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
              Text(
                '0/${trip.capacity} confirmed',
                style: SafraTypography.secondary,
              ),
              const Spacer(),
              Text('Occupancy: 0%', style: SafraTypography.secondary),
            ],
          ),
        ],
      ),
    );
  }

  String _shortDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')} ${_month(value.month)}';

  String _month(int value) => const [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][value];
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
                title: Text(reservation.referenceCode),
                subtitle: Text('${reservation.seatCount} spot(s)'),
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
      leading: Icon(icon, color: SafraColors.primary),
      title: Text(title, style: SafraTypography.cardTitle),
      subtitle: Text(subtitle, style: SafraTypography.secondary),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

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
            title: Text(
              reservation.referenceCode,
              style: SafraTypography.cardTitle,
            ),
            subtitle: Text('${reservation.seatCount} spot(s)'),
            trailing: AgencyStatusBadge(status: reservation.status),
          ),
          if (reservation.status == 'pending_review')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : () => onDecision('reject'),
                    child: const Text('Reject'),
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
                        : const Text('Confirm'),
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
        foregroundColor: SafraColors.primary,
        child: Text(
          profile.name.isEmpty ? 'A' : profile.name[0].toUpperCase(),
          style: SafraTypography.sectionHeading,
        ),
      ),
      const SizedBox(width: SafraSpacing.md),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(profile.name, style: SafraTypography.cardTitle),
            Text(
              _titleCase(profile.verificationStatus),
              style: SafraTypography.secondary,
            ),
            Text(profile.phone, style: SafraTypography.secondary),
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
    this.options = const [],
  });
  factory AgencyFormFieldDraft.fromModel(AgencyFormField field) =>
      AgencyFormFieldDraft(
        fieldKey: field.fieldKey,
        label: field.label,
        fieldType: field.fieldType,
        answerScope: field.answerScope,
        required: field.isRequired,
        options: field.options is List
            ? (field.options as List).map((item) => item.toString()).toList()
            : const [],
      );
  final String fieldKey;
  String label;
  String fieldType;
  String answerScope;
  bool required;
  List<String> options = const [];
  Map<String, dynamic> toJson(int sortOrder) => {
    'field_key': fieldKey,
    'label': label,
    'field_type': fieldType,
    'answer_scope': answerScope,
    'is_required': required,
    'options_json': options,
    'validation_json': const <String, dynamic>{},
    'allowed_mime_types': fieldType == 'file'
        ? const ['application/pdf', 'image/jpeg', 'image/png', 'image/webp']
        : const [],
    'max_file_count': fieldType == 'file' ? 1 : null,
    'is_active': true,
    'sort_order': sortOrder,
  };
}

class _FormFieldCard extends StatelessWidget {
  const _FormFieldCard({
    required this.field,
    required this.onEdit,
    required this.onDelete,
  });

  final AgencyFormFieldDraft field;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    child: ListTile(
      onTap: onEdit,
      title: Text(field.label),
      subtitle: Text(
        '${field.fieldType} · ${field.required ? 'Required' : 'Optional'}',
      ),
      trailing: IconButton(
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline),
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
  late String _fieldType;
  late String _answerScope;
  late bool _required;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.field.label);
    _fieldType = widget.field.fieldType;
    _answerScope = widget.field.answerScope;
    _required = widget.field.required;
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        SafraSpacing.screen,
        SafraSpacing.section,
        SafraSpacing.screen,
        MediaQuery.viewInsetsOf(context).bottom + SafraSpacing.section,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _label,
            decoration: const InputDecoration(labelText: 'Question label'),
          ),
          const SizedBox(height: SafraSpacing.lg),
          DropdownButtonFormField<String>(
            initialValue: _fieldType,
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
              if (value != null) setState(() => _fieldType = value);
            },
          ),
          const SizedBox(height: SafraSpacing.lg),
          DropdownButtonFormField<String>(
            initialValue: _answerScope,
            decoration: const InputDecoration(labelText: 'Applies to'),
            items: const [
              DropdownMenuItem(
                value: 'participant',
                child: Text('Each participant'),
              ),
              DropdownMenuItem(value: 'booking', child: Text('Booking')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _answerScope = value);
            },
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Required'),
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
                options: widget.field.options,
              ),
            ),
            child: const Text('Save question'),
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
