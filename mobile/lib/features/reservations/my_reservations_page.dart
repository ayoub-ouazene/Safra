import '../../l10n/localized_text.dart';
import '../../l10n/formatters.dart';
import '../../l10n/translation_lookup.dart';
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/feedback/async_state_widgets.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../core/widgets/last_synced_label.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/network/api_client.dart';
import '../../providers/offline_cache_providers.dart';
import '../../data/models/reservation_models.dart';
import '../../providers/reservation_providers.dart';
import 'reservation_details_page.dart';
import 'reservation_passes_page.dart';

class MyReservationsPage extends ConsumerStatefulWidget {
  const MyReservationsPage({super.key});
  @override
  ConsumerState<MyReservationsPage> createState() => _MyReservationsState();
}

class _MyReservationsState extends ConsumerState<MyReservationsPage> {
  String? status;
  @override
  Widget build(BuildContext context) {
    final reservations = ref.watch(myReservationsProvider);
    final sessionExpired =
        reservations.error is ApiException &&
        (reservations.error as ApiException).statusCode == 401;
    final items = sessionExpired ? null : reservations.valueOrNull;
    final filtered = items == null
        ? const <ReservationListItem>[]
        : status == null
        ? items
        : items.where((item) => item.status == status).toList();
    return Scaffold(
      appBar: const SafraPageAppBar(title: 'Bookings', showBack: false),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(offlineCacheProvider).invalidateCollections([
              'traveler_reservations',
            ], discardSaved: false);
            if (!mounted) return;
            try {
              ref.invalidate(myReservationsProvider);
              await ref.read(myReservationsProvider.future);
            } catch (_) {
              /* Shown by the provider. */
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              SafraSpacing.screen,
              12,
              SafraSpacing.screen,
              24,
            ),
            children: [
              const LocalizedText(
                'Your requests',
                style: SafraTypography.pageTitle,
              ),
              const LastSyncedLabel(
                scope: CacheScopeKey('traveler_reservations', 'all'),
              ),
              const SizedBox(height: 16),
              if (items != null)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final choice in <(String?, String)>[
                        (null, 'All'),
                        ('pending_review', 'Pending'),
                        ('confirmed', 'Confirmed'),
                        ('waitlisted', 'Waitlisted'),
                        ('cancellation_requested', 'Cancellation requested'),
                        ('rejected', 'Rejected'),
                        ('cancelled_by_traveler', 'Cancelled'),
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            showCheckmark: false,
                            shape: const StadiumBorder(),
                            selectedColor: SafraColors.primary,
                            side: BorderSide(
                              color: status == choice.$1
                                  ? SafraColors.primary
                                  : SafraColors.line,
                            ),
                            labelStyle: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: status == choice.$1
                                  ? Colors.white
                                  : SafraColors.muted,
                            ),
                            label: LocalizedText(
                              '${translateUi(context, choice.$2)}${choice.$1 == null ? ' (${items.length})' : ' (${items.where((item) => item.status == choice.$1).length})'}',
                              translate: false,
                            ),
                            selected: status == choice.$1,
                            onSelected: (_) =>
                                setState(() => status = choice.$1),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              if (items == null && reservations.isLoading)
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * .48).clamp(
                    220.0,
                    520.0,
                  ),
                  child: const Center(child: CircularProgressIndicator()),
                )
              else if (items == null && reservations.hasError)
                reservations.error is OfflineCacheMiss
                    ? SafraOfflineEmptyCard(
                        onRetry: () => ref.invalidate(myReservationsProvider),
                      )
                    : SafraErrorCard(
                        message: sessionExpired
                            ? 'Sign in to see your reservations.'
                            : 'Unable to load reservations. Check your connection and retry.',
                        onRetry: sessionExpired
                            ? () => context.push('/auth-method?mode=signin')
                            : () => ref.invalidate(myReservationsProvider),
                      )
              else if (reservations.hasError && items != null)
                const LocalizedText(
                  'Unable to load reservations. Check your connection and retry.',
                  style: SafraTypography.caption,
                ),
              if (items != null && filtered.isEmpty)
                const SafraEmptyCard(
                  message: 'No reservations in this category yet.',
                )
              else if (items != null)
                for (final reservation in filtered)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: SafraSurfaceCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const {
                                'confirmed',
                                'cancellation_requested',
                              }.contains(reservation.status)
                              ? ReservationPassesPage(
                                  reservationId: reservation.id,
                                )
                              : ReservationDetailsPage(
                                  reservationId: reservation.id,
                                ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor:
                                    reservation.status == 'confirmed'
                                    ? SafraColors.sage
                                    : SafraColors.neutralSurface,
                                child: Icon(
                                  reservation.status == 'confirmed'
                                      ? Icons.qr_code_rounded
                                      : Icons.confirmation_number_outlined,
                                  size: 21,
                                  color: reservation.status == 'confirmed'
                                      ? SafraColors.primary
                                      : SafraColors.muted,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: LocalizedText(
                                  reservation.tripTitle ??
                                      'Reservation request',
                                  style: SafraTypography.cardTitle.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              SafraStatusBadge(
                                reservation.status.replaceAll('_', ' '),
                                tone: SafraStatusTone.fromStatus(
                                  reservation.status,
                                ),
                              ),
                              SafraStatusBadge(
                                '${reservation.seatCount} traveler${reservation.seatCount == 1 ? '' : 's'}',
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          LocalizedText(
                            'Submitted ${localizedDateTime(context, reservation.submittedAt)}',
                            style: SafraTypography.caption,
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    const {
                                          'confirmed',
                                          'cancellation_requested',
                                        }.contains(reservation.status)
                                        ? context.l10n.qrPassOpen
                                        : context.l10n.uiSeeReservationDetails,
                                    style: const TextStyle(
                                      color: SafraColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.arrow_forward,
                                  size: 18,
                                  color: SafraColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
