import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../l10n/l10n.dart';
import '../../l10n/localized_text.dart';
import '../../providers/trip_providers.dart';
import 'trip_listing_sections.dart';
import '../reminders/reminder_service.dart';

class GuestTripDetailsPage extends ConsumerWidget {
  const GuestTripDetailsPage({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tripDetailsProvider(tripId));
    final l10n = context.l10n;
    return Scaffold(
      appBar: const SafraPageAppBar(title: 'Details', fallbackPath: '/guest'),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _GuestMessage(
          message: l10n.guestTripUnavailable,
          onRetry: () => ref.invalidate(tripDetailsProvider(tripId)),
        ),
        data: (trip) {
          if (trip == null ||
              trip.status != 'published' ||
              !trip.startsAt.isAfter(DateTime.now())) {
            return _GuestMessage(message: l10n.guestTripUnavailable);
          }
          ref.read(guestReminderHistoryProvider).record(tripId);
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              SafraSpacing.screen,
              12,
              SafraSpacing.screen,
              28,
            ),
            children: [
              ...tripListingSections(context, trip),
              const SizedBox(height: 18),
              SafraSurfaceCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.guestJoinTitle,
                      style: SafraTypography.sectionHeading,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.guestJoinDescription,
                      style: SafraTypography.secondary,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.push(
                        Uri(
                          path: '/auth-method',
                          queryParameters: {
                            'mode': 'signin',
                            'from': '/traveler/trip-details?trip_id=$tripId',
                          },
                        ).toString(),
                      ),
                      child: Text(l10n.guestSignIn),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => context.push('/register'),
                      child: Text(l10n.guestCreateAccount),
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

class _GuestMessage extends StatelessWidget {
  const _GuestMessage({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const LocalizedText('Retry')),
        ],
      ),
    ),
  );
}
