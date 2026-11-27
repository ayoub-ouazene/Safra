import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../reservations/review_reservation_page.dart';

class ParticipantsPage extends StatelessWidget {
  const ParticipantsPage({
    super.key,
    this.tripId,
    this.formVersionId,
    this.primaryName = 'Amina Benali',
    this.primaryPhone = '+213 555 12 34 56',
    this.bookingAnswers = const {},
    this.uploadedFileIds = const [],
  });

  final String? tripId;
  final String? formVersionId;
  final String primaryName;
  final String primaryPhone;
  final Map<String, String> bookingAnswers;
  final List<String> uploadedFileIds;

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: _ParticipantsContent(
      tripId: tripId,
      formVersionId: formVersionId,
      primaryName: primaryName,
      primaryPhone: primaryPhone,
      bookingAnswers: bookingAnswers,
      uploadedFileIds: uploadedFileIds,
    ),
  );
}

class _ParticipantsContent extends ConsumerStatefulWidget {
  const _ParticipantsContent({
    required this.tripId,
    required this.formVersionId,
    required this.primaryName,
    required this.primaryPhone,
    required this.bookingAnswers,
    required this.uploadedFileIds,
  });

  final String? tripId;
  final String? formVersionId;
  final String primaryName;
  final String primaryPhone;
  final Map<String, String> bookingAnswers;
  final List<String> uploadedFileIds;

  @override
  ConsumerState<_ParticipantsContent> createState() => _ParticipantsPageState();
}

class _ParticipantsPageState extends ConsumerState<_ParticipantsContent> {
  bool hasCompanion = true;

  @override
  Widget build(BuildContext context) {
    final count = hasCompanion ? 2 : 1;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Add Companions', showBack: true),
          const SizedBox(height: 16),
          Text(
            '$count traveler${count == 1 ? '' : 's'} on this request',
            style: SafraTypography.secondary,
          ),
          const SizedBox(height: 12),
          _PrimaryParticipant(name: widget.primaryName),
          const SizedBox(height: 12),
          if (hasCompanion)
            _CompanionCard(
              onRemove: () => setState(() => hasCompanion = false),
            ),
          if (!hasCompanion) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => setState(() => hasCompanion = true),
              child: const Text('+ Add Another Participant (5 spots left)'),
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ReviewReservationPage(
                  tripId: widget.tripId,
                  formVersionId: widget.formVersionId,
                  primaryName: widget.primaryName,
                  primaryPhone: widget.primaryPhone,
                  includeCompanion: hasCompanion,
                  bookingAnswers: widget.bookingAnswers,
                  uploadedFileIds: widget.uploadedFileIds,
                ),
              ),
            ),
            child: const Text('Review Reservation'),
          ),
        ],
      ),
    );
  }
}

class _PrimaryParticipant extends StatelessWidget {
  const _PrimaryParticipant({this.name = 'Amina Benali'});

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: SafraColors.surface,
      borderRadius: SafraShapes.cardRadius,
      border: const Border.fromBorderSide(SafraShapes.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('1. $name', style: SafraTypography.cardTitle),
        const SizedBox(height: 8),
        const SafraStatusBadge(
          'Primary Booker',
          tone: SafraStatusTone.positive,
        ),
      ],
    ),
  );
}

class _CompanionCard extends StatelessWidget {
  const _CompanionCard({required this.onRemove});
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
    decoration: BoxDecoration(
      color: SafraColors.surface,
      borderRadius: SafraShapes.cardRadius,
      border: const Border.fromBorderSide(SafraShapes.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                '2. Yasmine Benali',
                style: SafraTypography.cardTitle,
              ),
            ),
            TextButton(onPressed: onRemove, child: const Text('× Remove')),
          ],
        ),
        const Text('Date of Birth', style: SafraTypography.secondary),
        const TextField(
          decoration: InputDecoration(hintText: '14 / 09 / 1999'),
        ),
        const SizedBox(height: 8),
        const Text(
          'ID document attached: ID_Yasmine.pdf',
          style: SafraTypography.secondary,
        ),
      ],
    ),
  );
}
