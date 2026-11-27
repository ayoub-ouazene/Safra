import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/network/api_config.dart';
import '../../providers/api_providers.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import 'request_submitted_page.dart';

class ReviewReservationPage extends StatelessWidget {
  const ReviewReservationPage({
    super.key,
    this.tripId,
    this.formVersionId,
    this.primaryName = 'Amina Benali',
    this.primaryPhone = '+213 555 12 34 56',
    this.includeCompanion = true,
    this.bookingAnswers = const {},
    this.uploadedFileIds = const [],
  });

  final String? tripId;
  final String? formVersionId;
  final String primaryName;
  final String primaryPhone;
  final bool includeCompanion;
  final Map<String, String> bookingAnswers;
  final List<String> uploadedFileIds;

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: _ReviewReservationContent(
      tripId: tripId,
      formVersionId: formVersionId,
      primaryName: primaryName,
      primaryPhone: primaryPhone,
      includeCompanion: includeCompanion,
      bookingAnswers: bookingAnswers,
      uploadedFileIds: uploadedFileIds,
    ),
  );
}

class _ReviewReservationContent extends ConsumerWidget {
  const _ReviewReservationContent({
    required this.tripId,
    required this.formVersionId,
    required this.primaryName,
    required this.primaryPhone,
    required this.includeCompanion,
    required this.bookingAnswers,
    required this.uploadedFileIds,
  });

  final String? tripId;
  final String? formVersionId;
  final String primaryName;
  final String primaryPhone;
  final bool includeCompanion;
  final Map<String, String> bookingAnswers;
  final List<String> uploadedFileIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Review Reservation', showBack: true),
          const SizedBox(height: 16),
          const _ReviewCard(
            title: 'Trip',
            child: Text(
              'Timimoun Red Oasis Trek\n14–16 November 2026 · Nomad Algeria',
              style: SafraTypography.body,
            ),
          ),
          const SizedBox(height: 12),
          const _ReviewCard(
            title: 'Participants',
            child: Text(
              'Amina Benali · Primary\nYasmine Benali · Companion',
              style: SafraTypography.body,
            ),
          ),
          const SizedBox(height: 12),
          const _ReviewCard(
            title: 'Price',
            child: Text(
              '2 travelers × 18,500 DZD\nTotal 37,000 DZD',
              style: SafraTypography.body,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              if (ApiConfig.useApi && tripId != null && formVersionId != null) {
                try {
                  final reservation = await ref
                      .read(reservationsRepositoryProvider)
                      .submit(
                        tripId: tripId!,
                        formVersionId: formVersionId!,
                        participants: [
                          {
                            'full_name': primaryName,
                            'phone_e164': primaryPhone,
                            'email': null,
                            'date_of_birth': null,
                          },
                          if (includeCompanion)
                            {
                              'full_name': 'Yasmine Benali',
                              'phone_e164': null,
                              'email': null,
                              'date_of_birth': null,
                            },
                        ],
                        bookingAnswers: bookingAnswers.entries
                            .map(
                              (entry) => {
                                'field_id': entry.key,
                                'value': entry.value,
                                'file_ids': uploadedFileIds,
                              },
                            )
                            .toList(),
                        idempotencyKey: const Uuid().v4(),
                      );
                  if (context.mounted) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RequestSubmittedPage(
                          referenceCode: reservation.referenceCode,
                          status: reservation.status,
                          seatCount: reservation.seatCount,
                        ),
                      ),
                    );
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Unable to submit reservation request.'),
                      ),
                    );
                  }
                }
              } else {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const RequestSubmittedPage(),
                  ),
                );
              }
            },
            child: const Text('Submit Reservation Request'),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: SafraTypography.cardTitle.copyWith(color: SafraColors.primary),
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}
