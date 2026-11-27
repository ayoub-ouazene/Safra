import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../reservations/review_reservation_page.dart';

class ParticipantsPage extends StatefulWidget {
  const ParticipantsPage({super.key});

  @override
  State<ParticipantsPage> createState() => _ParticipantsPageState();
}

class _ParticipantsPageState extends State<ParticipantsPage> {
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
          const _PrimaryParticipant(),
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
              MaterialPageRoute(builder: (_) => const ReviewReservationPage()),
            ),
            child: const Text('Review Reservation'),
          ),
        ],
      ),
    );
  }
}

class _PrimaryParticipant extends StatelessWidget {
  const _PrimaryParticipant();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: SafraColors.surface,
      borderRadius: SafraShapes.cardRadius,
      border: const Border.fromBorderSide(SafraShapes.border),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('1. Amina Benali', style: SafraTypography.cardTitle),
        SizedBox(height: 8),
        SafraStatusBadge('Primary Booker', tone: SafraStatusTone.positive),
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
