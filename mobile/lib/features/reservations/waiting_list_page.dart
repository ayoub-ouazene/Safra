import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_config.dart';
import '../../providers/api_providers.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import 'withdraw_reservation_dialog.dart';

class WaitingListPage extends StatelessWidget {
  const WaitingListPage({super.key, this.reservationId});

  final String? reservationId;

  @override
  Widget build(BuildContext context) =>
      ProviderScope(child: _WaitingListContent(reservationId: reservationId));
}

class _WaitingListContent extends ConsumerWidget {
  const _WaitingListContent({required this.reservationId});

  final String? reservationId;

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
          const SafraPageHeader(title: 'Waiting List', showBack: true),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SafraColors.paleYellow,
              borderRadius: SafraShapes.cardRadius,
              border: Border.all(color: SafraColors.goldenYellow),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Position 3', style: SafraTypography.sectionHeading),
                SizedBox(height: 6),
                Text(
                  'Taghit Dunes & Sunset Camp is full. The agency will review the waiting list if a place opens.',
                  style: SafraTypography.body,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () async {
              final leave = await showWithdrawReservationDialog(
                context,
                confirmed: false,
              );
              if (leave && context.mounted) {
                if (ApiConfig.useApi && reservationId != null) {
                  try {
                    await ref
                        .read(reservationsRepositoryProvider)
                        .withdraw(reservationId!);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Unable to leave the waiting list.'),
                        ),
                      );
                    }
                    return;
                  }
                }
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('You left the waiting list')),
                );
              }
            },
            child: const Text('Leave Waiting List'),
          ),
        ],
      ),
    );
  }
}
