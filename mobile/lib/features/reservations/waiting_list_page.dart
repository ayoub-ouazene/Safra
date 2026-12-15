import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/dependencies.dart';
import '../../core/state/load_cubit.dart';
import '../../core/storage/cache_changes.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_theme.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/feedback/async_state_widgets.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../data/models/reservation_models.dart';
import '../../l10n/localized_text.dart';
import '../shared_cubits.dart';
import 'withdraw_reservation_dialog.dart';

class WaitingListPage extends StatelessWidget {
  const WaitingListPage({super.key, required this.reservationId});
  final String reservationId;
  @override
  Widget build(BuildContext context) {
    return LoadView<ReservationDetails?>(
      key: ValueKey(reservationId),
      collection: 'traveler_reservation_detail',
      fetch: () =>
          context.read<AppServices>().reservationDetails(reservationId),
      builder: _content,
    );
  }

  Widget _content(BuildContext context, LoadState<ReservationDetails?> state) {
    return Scaffold(
      appBar: const SafraPageAppBar(title: 'Waiting List'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
            state.when(
              loading: () => SizedBox(
                height: (MediaQuery.sizeOf(context).height * .55).clamp(
                  240.0,
                  560.0,
                ),
                child: const Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => TextButton(
                onPressed: () => context.read<CacheChanges>().changed(
                  'traveler_reservation_detail',
                ),
                child: const LocalizedText('Unable to load reservation. Retry'),
              ),
              data: (reservation) {
                if (reservation == null) {
                  return const LocalizedText('Reservation not found.');
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      reservation.trip.title,
                      style: SafraTypography.sectionHeading,
                    ),
                    const SizedBox(height: 8),
                    SafraStatusBadge(
                      'Status: ${reservation.status.replaceAll('_', ' ')}',
                      tone: SafraStatusTone.fromStatus(reservation.status),
                    ),
                    ExpansionTile(
                      title: const LocalizedText('Booking reference'),
                      children: [SelectableText(reservation.referenceCode)],
                    ),
                    const SizedBox(height: 12),
                    const LocalizedText(
                      'The agency reviews waitlisted requests and chooses replacements manually. No seat is assigned automatically.',
                      style: SafraTypography.body,
                    ),
                    if (reservation.status == 'waitlisted')
                      OutlinedButton(
                        style: safraOutlineButtonStyle(
                          foreground: SafraColors.error,
                        ),
                        onPressed: () async {
                          final leave = await showWithdrawReservationDialog(
                            context,
                            confirmed: false,
                          );
                          if (!leave || !context.mounted) return;
                          try {
                            await context.read<ReservationsCubit>().withdraw(
                              reservationId,
                            );
                            if (!context.mounted) return;
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SafraFeedback.info('You left the waiting list'),
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SafraFeedback.error(
                                  'Unable to leave the waiting list.',
                                ),
                              );
                            }
                          }
                        },
                        child: const LocalizedText('Leave waiting list'),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
