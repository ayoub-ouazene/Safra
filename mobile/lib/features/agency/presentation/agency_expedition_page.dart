import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../app/startup_splash.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_theme.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/feedback/async_state_widgets.dart';
import '../../../l10n/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../l10n/localized_text.dart';
import '../../../providers/trip_providers.dart';
import '../agency_models.dart';
import '../public_agency_profile_page.dart';
import '../agency_provider.dart';
import 'agency_design.dart';
import 'agency_widgets.dart';
import '../../trip_details/trip_sharing.dart';
import '../../trip_location/traveler_map.dart';

class AgencyTripManagementPage extends ConsumerStatefulWidget {
  const AgencyTripManagementPage({required this.tripId, super.key});

  final String tripId;

  @override
  ConsumerState<AgencyTripManagementPage> createState() =>
      _AgencyTripManagementPageState();
}

class _AgencyTripManagementPageState
    extends ConsumerState<AgencyTripManagementPage> {
  AgencyTrip? _confirmedTrip;
  bool _busy = false;
  bool _previewReviewed = false;
  String? _templateRequest;
  String? _publicationError;

  String get _path => '/agency/trips/${widget.tripId}';

  @override
  Widget build(BuildContext context) {
    final provider = agencyTripProvider(widget.tripId);
    final loaded = ref.watch(provider);
    ref.listen(provider, (_, next) {
      final confirmed = _confirmedTrip;
      if (confirmed != null &&
          next is AsyncData<AgencyTrip> &&
          (next.value.status == confirmed.status ||
              (confirmed.status == 'published' &&
                  const {
                    'cancelled',
                    'completed',
                    'archived',
                  }.contains(next.value.status)))) {
        setState(() => _confirmedTrip = null);
      }
    });
    if (loaded.hasValue || !loaded.isLoading) {
      markStartupContentReady(ref, context, routePath: _path);
    }
    final trip = _confirmedTrip ?? loaded.valueOrNull;
    final isDraft = trip?.status == 'draft';
    return Scaffold(
      appBar: AgencyTopBar(
        title: switch (trip?.status) {
          null => 'Expedition',
          'draft' => 'Prepare Expedition',
          _ => 'Manage Expedition',
        },
        fallbackPath: '/agency/trips',
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: trip == null
          ? loaded.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Padding(
                padding: const EdgeInsets.all(SafraSpacing.screen),
                child: error is AgencyTripUnavailable
                    ? Column(
                        children: [
                          Text(context.l10n.uiTripDetailsUnavailable),
                          TextButton(
                            onPressed: () => context.go('/agency/trips'),
                            child: const LocalizedText('Trips'),
                          ),
                        ],
                      )
                    : SafraErrorCard(
                        message: error.toString(),
                        onRetry: () => ref.invalidate(agencyTripsProvider),
                      ),
              ),
              data: (_) => const SizedBox.shrink(),
            )
          : ListView(
              padding: const EdgeInsets.all(SafraSpacing.screen),
              children: isDraft ? _preparation(trip) : _management(trip),
            ),
    );
  }

  List<Widget> _preparation(AgencyTrip trip) {
    final l10n = context.l10n;
    final form = ref.watch(agencyFormProvider(trip.id));
    final cover = ref.watch(agencyCoverProvider(trip.id));
    final formValue = form.valueOrNull;
    final formReady =
        formValue?.hasPublishedVersion ??
        (formValue?.isCurrent == true &&
            formValue?.versionStatus == 'published');
    final coverReady = cover.valueOrNull != null;
    final checking = form.isLoading || cover.isLoading;
    final unavailable = form.hasError || cover.hasError;
    final offline =
        ref.watch(connectionStatusProvider) == SafraConnection.offline;
    final ready =
        formReady && coverReady && !checking && !unavailable && !offline;
    final informationSaved =
        trip.title.trim().isNotEmpty &&
        trip.description.trim().isNotEmpty &&
        trip.departureCity.trim().isNotEmpty &&
        trip.destinationCity.trim().isNotEmpty &&
        trip.capacity > 0 &&
        trip.startsAt != null &&
        trip.endsAt != null &&
        !trip.endsAt!.isBefore(trip.startsAt!);

    return [
      _DraftSummary(trip: trip),
      const SizedBox(height: SafraSpacing.section),
      AgencySectionHeading(title: l10n.expeditionPreparationProgress),
      const SizedBox(height: SafraSpacing.sm),
      AgencyCard(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              _ProgressRow(
                l10n.expeditionTripInformation,
                informationSaved
                    ? l10n.expeditionDraftSaved
                    : l10n.expeditionCheckInformation,
                complete: informationSaved,
                onTap: _openLogistics,
              ),
              _ProgressRow(
                l10n.expeditionCoverImage,
                _requirementLabel(cover, coverReady, l10n.expeditionAddCover),
                complete: coverReady && !cover.isLoading && !cover.hasError,
                onTap: _openCover,
              ),
              _ProgressRow(
                l10n.expeditionRegistrationForm,
                _requirementLabel(form, formReady, l10n.expeditionPublishForm),
                complete: formReady && !form.isLoading && !form.hasError,
                onTap: _openForm,
              ),
              _ProgressRow(
                l10n.uiPreviewPublicListing,
                _previewReviewed
                    ? l10n.expeditionReviewed
                    : l10n.expeditionOptional,
                complete: _previewReviewed,
                onTap: _openPreview,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: SafraSpacing.section),
      AgencySectionHeading(title: l10n.expeditionPrepareOptions),
      const SizedBox(height: SafraSpacing.sm),
      _actions([
        AgencyActionRow(
          icon: Icons.image_outlined,
          title: l10n.expeditionCoverImageTitle,
          subtitle: l10n.expeditionCoverImageDescription,
          onTap: _openCover,
        ),
        _form(),
        _logistics(trip),
        _preview(),
      ]),
      const SizedBox(height: SafraSpacing.section),
      if (unavailable)
        SafraErrorCard(
          message: l10n.expeditionReadinessUnavailable,
          onRetry: _refreshPreparation,
        ),
      if (offline)
        Padding(
          padding: const EdgeInsets.only(bottom: SafraSpacing.sm),
          child: Text(l10n.expeditionConnectToPublish),
        ),
      if (_publicationError case final error?)
        Padding(
          padding: const EdgeInsets.only(bottom: SafraSpacing.sm),
          child: Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      FilledButton.icon(
        onPressed: informationSaved && ready && !_busy
            ? () => _publish(trip)
            : null,
        icon: _busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.publish),
        label: Text(
          _busy ? l10n.expeditionPublishing : l10n.uiPublishTrip,
          style: const TextStyle(fontFamily: 'Inter'),
        ),
      ),
      TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).maybePop(),
        child: Text(l10n.expeditionSaveAndExit),
      ),
      if (trip.canDelete) _deleteButton(trip),
    ];
  }

  String _requirementLabel(
    AsyncValue<Object?> value,
    bool ready,
    String missing,
  ) {
    final l10n = context.l10n;
    if (value.hasError) return l10n.expeditionStatusUnavailable;
    if (value.isLoading) return l10n.expeditionChecking;
    return ready ? l10n.expeditionComplete : missing;
  }

  List<Widget> _management(AgencyTrip trip) {
    final published = trip.status == 'published';
    final shareable =
        published && trip.startsAt?.isAfter(DateTime.now()) == true;
    final l10n = context.l10n;
    final offline =
        ref.watch(connectionStatusProvider) == SafraConnection.offline;
    return [
      if (published || trip.publishedAt != null) ...[
        AgencyCard(child: _Occupancy(trip: trip)),
        const SizedBox(height: SafraSpacing.section),
        AgencySectionHeading(title: l10n.expeditionParticipantManagement),
        const SizedBox(height: SafraSpacing.sm),
        _actions([
          if (published)
            AgencyActionRow(
              icon: Icons.fact_check_outlined,
              title: 'Review participant requests',
              subtitle: 'Review requests and make decisions',
              onTap: () => context.push('$_path/requests'),
            ),
          AgencyActionRow(
            icon: Icons.people_outline,
            title: 'Participants roster',
            subtitle: 'View confirmed travelers',
            onTap: () => context.push('$_path/participants'),
          ),
          if (published)
            AgencyActionRow(
              icon: Icons.hourglass_bottom,
              title: 'Waiting List',
              subtitle: 'View the FIFO waiting queue',
              onTap: () => context.push('$_path/waiting-list'),
            ),
        ]),
        const SizedBox(height: SafraSpacing.section),
        AgencySectionHeading(title: l10n.checkinTitle),
        const SizedBox(height: SafraSpacing.sm),
        _actions([
          AgencyActionRow(
            icon: Icons.qr_code_scanner,
            title: l10n.checkinRoster,
            subtitle: l10n.checkinScan,
            onTap: () => context.push('$_path/check-in'),
          ),
          if (published &&
              ref.watch(agencyProfileProvider).valueOrNull?.hasActivePro ==
                  true &&
              trip.startsAt?.isAfter(DateTime.now()) == false &&
              trip.endsAt?.isAfter(DateTime.now()) == true)
            AgencyActionRow(
              icon: Icons.map_outlined,
              title: l10n.liveMap,
              subtitle: l10n.liveMapHint,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TravelerMap(tripId: widget.tripId),
                ),
              ),
            ),
        ]),
        const SizedBox(height: SafraSpacing.section),
      ],
      AgencySectionHeading(title: l10n.expeditionManagement),
      const SizedBox(height: SafraSpacing.sm),
      if (trip.endsAt?.isBefore(DateTime.now()) == true &&
          const {'published', 'completed', 'archived'}.contains(trip.status))
        OutlinedButton.icon(
          onPressed: offline || _busy ? null : () => _useTemplate(trip),
          icon: const Icon(Icons.copy_outlined),
          label: Text(l10n.tripUseTemplate),
        ),
      if (shareable) ...[
        OutlinedButton.icon(
          onPressed: _busy || offline
              ? null
              : () => context.push('$_path/published-details'),
          icon: const Icon(Icons.edit_outlined),
          label: Text(l10n.publishedTripEdit),
        ),
        if (offline) Text(l10n.publishedTripOffline),
        const SizedBox(height: SafraSpacing.sm),
      ],
      _actions([
        if (trip.endsAt?.isBefore(DateTime.now()) == true &&
            const {'published', 'completed'}.contains(trip.status))
          AgencyActionRow(
            icon: Icons.collections_outlined,
            title: l10n.memoriesAgencyAction,
            subtitle: l10n.memoriesAgencySubtitle,
            onTap: () => context.push('$_path/memories'),
          ),
        if (shareable)
          AgencyActionRow(
            icon: Icons.ios_share_outlined,
            title: l10n.tripShareTitle,
            subtitle: l10n.tripShareDescription,
            onTap: () => shareTrip(context, trip.id, trip.title),
          ),
        if (published)
          AgencyActionRow(
            icon: Icons.campaign_outlined,
            title: 'Broadcast Trip Announcement',
            subtitle: 'Send an update to confirmed travelers',
            onTap: () => context.push('$_path/announcements'),
          ),
        if (published) _form() else _logistics(trip),
        _preview(),
      ]),
      if (shareable && trip.canDelete) _deleteButton(trip),
      if (published) ...[
        const SizedBox(height: SafraSpacing.section),
        OutlinedButton.icon(
          style: safraOutlineButtonStyle(foreground: SafraColors.error),
          onPressed: _busy ? null : () => _cancel(trip),
          icon: const Icon(Icons.cancel_outlined),
          label: const LocalizedText(
            'Cancel trip',
            style: TextStyle(fontFamily: 'Inter'),
          ),
        ),
      ],
    ];
  }

  Future<void> _useTemplate(AgencyTrip trip) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final requestId = _templateRequest ??= const Uuid().v4();
      final draft = await ref
          .read(agencyRepositoryProvider)
          .useTemplate(trip.id, requestId);
      if (!mounted) return;
      ref.invalidate(agencyTripsProvider);
      _templateRequest = null;
      context.push('/agency/trips/${draft.id}');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.tripTemplateError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _actions(List<Widget> children) => AgencyCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Column(children: children),
  );

  Widget _logistics(AgencyTrip trip) => AgencyActionRow(
    icon: Icons.edit_outlined,
    title: trip.status == 'published'
        ? 'Edit Trip Logistics & Inclusions'
        : context.l10n.expeditionLogistics,
    subtitle: trip.status == 'draft'
        ? context.l10n.expeditionUpdateLogistics
        : context.l10n.expeditionViewLogistics,
    onTap: _openLogistics,
  );

  Widget _form() => AgencyActionRow(
    icon: Icons.dynamic_form_outlined,
    title: 'Registration Form Builder',
    subtitle: 'Configure traveler questions',
    onTap: _openForm,
  );

  Widget _preview() => AgencyActionRow(
    icon: Icons.remove_red_eye_outlined,
    title: 'Preview public listing',
    subtitle: 'See what travelers will see',
    onTap: _openPreview,
  );

  void _openLogistics() => context.push('$_path/edit');

  void _openCover() => context.push('$_path/media?from=preparation');

  void _openForm() => context.push('$_path/form');

  Future<void> _openPreview() async {
    await context.push('$_path/preview');
    if (mounted) setState(() => _previewReviewed = true);
  }

  void _refreshPreparation() {
    ref.invalidate(agencyFormProvider(widget.tripId));
    ref.invalidate(agencyCoverProvider(widget.tripId));
  }

  Future<void> _publish(AgencyTrip trip) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _publicationError = null;
    });
    try {
      final published = await ref
          .read(agencyRepositoryProvider)
          .publishTrip(trip.id);
      if (!mounted) return;
      if (published.status != 'published') {
        setState(
          () => _publicationError = context.l10n.expeditionPublishFailed,
        );
        return;
      }
      _acceptTrip(published);
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Trip published'));
    } on ApiException catch (error) {
      if (!mounted) return;
      final l10n = context.l10n;
      setState(
        () => _publicationError = switch (error.code) {
          'TRIP_PUBLICATION_INCOMPLETE' => l10n.expeditionRequirementsChanged,
          'TRIP_COVER_ASSET_INVALID' => l10n.expeditionAddCover,
          _ => l10n.expeditionPublishFailed,
        },
      );
      if (error.statusCode == 409) _refreshPreparation();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _acceptTrip(AgencyTrip trip) {
    setState(() => _confirmedTrip = trip);
    ref.invalidate(agencyTripsProvider);
    ref.invalidate(agencyTripProvider(trip.id));
    ref.invalidate(exploreTripsProvider);
    ref.invalidate(tripDetailsProvider(trip.id));
  }

  Widget _deleteButton(AgencyTrip trip) => TextButton(
    onPressed: _busy ? null : () => _deleteTrip(trip),
    child: Text(context.l10n.tripDelete),
  );

  Future<void> _deleteTrip(AgencyTrip trip) async {
    final l10n = context.l10n;
    void message(String value) =>
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(value)));
    if (ref.read(connectionStatusProvider) == SafraConnection.offline) {
      message(l10n.tripDeleteOffline);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.tripDelete),
        content: Text('${trip.title}\n\n${l10n.tripDeletePrompt}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const LocalizedText('Keep trip'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SafraColors.error),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l10n.tripDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(agencyRepositoryProvider).deleteTrip(trip.id);
      if (!mounted) return;
      ref.invalidate(agencyTripsProvider);
      ref.invalidate(agencyTripProvider(trip.id));
      ref.invalidate(agencyFormProvider(trip.id));
      ref.invalidate(agencyCoverProvider(trip.id));
      ref.invalidate(exploreTripsProvider);
      ref.invalidate(tripDetailsProvider(trip.id));
      ref.invalidate(publicAgencyProfileProvider);
      context.go('/agency/trips');
    } on ApiException catch (error) {
      if (mounted && error.code == 'TRIP_DELETE_CONFLICT') {
        ref.invalidate(agencyTripsProvider);
      }
      if (mounted)
        message(switch (error.code) {
          'OFFLINE_ACTION' => l10n.tripDeleteOffline,
          'TRIP_DELETE_CONFLICT' => l10n.tripDeleteConflict,
          _ => l10n.tripDeleteError,
        });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(AgencyTrip trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const LocalizedText('Cancel trip?'),
        content: const LocalizedText('Confirmed travelers will be notified.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const LocalizedText('Keep trip'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SafraColors.error),
            onPressed: () => Navigator.pop(dialog, true),
            child: const LocalizedText('Cancel trip'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;
    setState(() => _busy = true);
    try {
      final cancelled = await ref
          .read(agencyRepositoryProvider)
          .cancelTrip(trip.id);
      if (!mounted) return;
      _acceptTrip(cancelled);
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.status('Trip cancelled', 'cancelled'));
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow(
    this.title,
    this.status, {
    required this.complete,
    required this.onTap,
  });

  final String title;
  final String status;
  final bool complete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    dense: true,
    onTap: onTap,
    leading: Icon(
      complete ? Icons.check_circle_outline : Icons.circle_outlined,
      color: complete ? SafraColors.primary : SafraColors.muted,
    ),
    title: Text(title),
    subtitle: Text(status),
    trailing: Icon(
      Directionality.of(context) == TextDirection.rtl
          ? Icons.chevron_left
          : Icons.chevron_right,
      size: 20,
      color: AgencyDesign.muted,
    ),
  );
}

class _DraftSummary extends StatelessWidget {
  const _DraftSummary({required this.trip});

  final AgencyTrip trip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AgencyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  trip.title,
                  style: SafraTypography.sectionHeading.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: SafraSpacing.sm),
              AgencyStatusBadge(status: trip.status),
            ],
          ),
          const SizedBox(height: SafraSpacing.sm),
          Text(l10n.expeditionRoute(trip.departureCity, trip.destinationCity)),
          const SizedBox(height: 4),
          Text(
            trip.startsAt == null || trip.endsAt == null
                ? l10n.tripDatesPending
                : l10n.expeditionDateRange(
                    localizedShortDate(context, trip.startsAt!),
                    localizedShortDate(context, trip.endsAt!),
                    l10n.dayCount(trip.durationDays),
                  ),
            style: SafraTypography.secondary,
          ),
          const SizedBox(height: SafraSpacing.sm),
          Wrap(
            spacing: SafraSpacing.lg,
            runSpacing: SafraSpacing.xs,
            children: [
              Text(l10n.expeditionCapacity(trip.capacity)),
              Text(localizedDzd(context, trip.price)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Occupancy extends ConsumerWidget {
  const _Occupancy({required this.trip});

  final AgencyTrip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = agencyReservationsProvider(
      AgencyReservationQuery(trip.id),
    );
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: Text(l10n.expeditionOccupancyUnavailable),
          ),
          data: (reservations) {
            final seats = reservations.occupiedSeats;
            final ratio = trip.capacity > 0 ? seats / trip.capacity : 0.0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      l10n.expeditionConfirmedSeats(seats, trip.capacity),
                      style: SafraTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      l10n.expeditionOccupancy((100 * ratio).round()),
                      style: SafraTypography.secondary.copyWith(
                        color: SafraColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: ratio.clamp(0.0, 1.0),
                  minHeight: 7,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: SafraColors.sage,
                ),
              ],
            );
          },
        );
  }
}
