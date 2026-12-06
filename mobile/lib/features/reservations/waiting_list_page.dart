import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

import '../../core/widgets/feedback/async_state_widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_theme.dart';
import '../../providers/api_providers.dart';
import '../../providers/reservation_detail_providers.dart';
import '../../providers/reservation_providers.dart';
import 'withdraw_reservation_dialog.dart';

class WaitingListPage extends ConsumerWidget {
  const WaitingListPage({super.key, required this.reservationId});
  final String reservationId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reservationDetailsProvider(reservationId));
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
            const SafraPageHeader(title: 'Waiting List', showBack: true),
            const SizedBox(height: 16),
            state.when(
              loading: () => SizedBox(
                height: (MediaQuery.sizeOf(context).height * .55).clamp(
                  240.0,
                  560.0,
                ),
                child: const Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => TextButton(
                onPressed: () =>
                    ref.invalidate(reservationDetailsProvider(reservationId)),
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
                    LocalizedText(
                      'Reference: ${reservation.referenceCode}',
                      style: SafraTypography.secondary,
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
                            await ref
                                .read(reservationsRepositoryProvider)
                                .withdraw(reservationId);
                            if (!context.mounted) return;
                            ref.invalidate(
                              reservationDetailsProvider(reservationId),
                            );
                            ref.invalidate(myReservationsProvider);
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
