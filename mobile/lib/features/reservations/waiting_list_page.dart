import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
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
                child: const Text('Unable to load reservation. Retry'),
              ),
              data: (reservation) {
                if (reservation == null) {
                  return const Text('Reservation not found.');
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reservation.trip.title,
                      style: SafraTypography.sectionHeading,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Status: ${reservation.status.replaceAll('_', ' ')}',
                      style: SafraTypography.body,
                    ),
                    Text(
                      'Reference: ${reservation.referenceCode}',
                      style: SafraTypography.secondary,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'The agency reviews waitlisted requests and chooses replacements manually. No seat is assigned automatically.',
                      style: SafraTypography.body,
                    ),
                    if (reservation.status == 'waitlisted')
                      OutlinedButton(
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
                            ref.invalidate(
                              reservationDetailsProvider(reservationId),
                            );
                            ref.invalidate(myReservationsProvider);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('You left the waiting list'),
                                ),
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Unable to leave the waiting list.',
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        child: const Text('Leave waiting list'),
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
