import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/reservation_models.dart';
import '../../providers/reservation_providers.dart';
import 'reservation_details_page.dart';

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
    final items = reservations.valueOrNull ?? const <ReservationListItem>[];
    final filtered = status == null
        ? items
        : items.where((item) => item.status == status).toList();
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            final refreshed = ref.refresh(myReservationsProvider.future);
            await refreshed;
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
              const SafraPageHeader(title: 'My Reservations'),
              const SizedBox(height: 12),
              const Text('Your requests', style: SafraTypography.pageTitle),
              const SizedBox(height: 16),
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
                          label: Text(
                            '${choice.$2}${choice.$1 == null ? ' (${items.length})' : ' (${items.where((item) => item.status == choice.$1).length})'}',
                          ),
                          selected: status == choice.$1,
                          onSelected: (_) => setState(() => status = choice.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (reservations.isLoading)
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * .48).clamp(
                    220.0,
                    520.0,
                  ),
                  child: const Center(child: CircularProgressIndicator()),
                )
              else if (reservations.hasError) ...[
                Text(
                  reservations.error is DioException &&
                          (reservations.error as DioException)
                                  .response
                                  ?.statusCode ==
                              401
                      ? 'Sign in to see your reservations.'
                      : 'Unable to load reservations. Check your connection and retry.',
                ),
                if (reservations.error is DioException &&
                    (reservations.error as DioException).response?.statusCode ==
                        401)
                  TextButton(
                    onPressed: () => context.push('/login'),
                    child: const Text('Sign in'),
                  )
                else
                  TextButton(
                    onPressed: () => ref.invalidate(myReservationsProvider),
                    child: const Text('Retry'),
                  ),
              ] else if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No reservations in this category yet.'),
                )
              else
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
                                color: SafraColors.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  reservation.referenceCode,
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
                              Chip(
                                label: Text(
                                  reservation.status.replaceAll('_', ' '),
                                ),
                                backgroundColor: SafraColors.sage,
                              ),
                              Chip(
                                label: Text(
                                  '${reservation.seatCount} traveler${reservation.seatCount == 1 ? '' : 's'}',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Submitted ${reservation.submittedAt.toLocal()}',
                            style: SafraTypography.caption,
                          ),
                          const SizedBox(height: 12),
                          const Align(
                            alignment: Alignment.centerRight,
                            child: Text(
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
