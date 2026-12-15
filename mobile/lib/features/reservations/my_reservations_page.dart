import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/cache_changes.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/feedback/async_state_widgets.dart';
import '../../core/widgets/last_synced_label.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/reservation_models.dart';
import '../../l10n/formatters.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/translation_lookup.dart';
import '../shared_cubits.dart';
import 'reservation_details_page.dart';

class MyReservationsPage extends StatefulWidget {
  const MyReservationsPage({super.key});
  @override
  State<MyReservationsPage> createState() => _MyReservationsState();
}

class _MyReservationsState extends State<MyReservationsPage> {
  String? status;
  @override
  Widget build(BuildContext context) {
    final reservations = context.watch<ReservationsCubit>().current;
    final sessionExpired =
        reservations.error is ApiException &&
        (reservations.error as ApiException).statusCode == 401;
    final items = sessionExpired ? null : reservations.value;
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
            await context.read<OfflineCacheService>().invalidateCollections([
              'traveler_reservations',
            ], discardSaved: false);
            if (!context.mounted) return;
            await context.read<ReservationsCubit>().ensureLoaded();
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
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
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
                        onRetry: () =>
                            context.read<ReservationsCubit>().refresh(),
                      )
                    : SafraErrorCard(
                        message: sessionExpired
                            ? 'Sign in to see your reservations.'
                            : 'Unable to load reservations. Check your connection and retry.',
                        onRetry: sessionExpired
                            ? () => context.push('/login')
                            : () => context.read<ReservationsCubit>().refresh(),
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
                          builder: (_) => ReservationDetailsPage(
                            reservationId: reservation.id,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.confirmation_number_outlined,
                                color: SafraColors.muted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: LocalizedText(
                                  reservation.tripTitle ??
                                      'Reservation request',
                                  style: SafraTypography.cardTitle,
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                color: SafraColors.muted,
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
                          const Align(
                            alignment: Alignment.centerRight,
                            child: LocalizedText(
                              'See reservation details',
                              style: TextStyle(
                                color: SafraColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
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
