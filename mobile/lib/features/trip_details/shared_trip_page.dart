import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../data/models/trip_models.dart';
import '../../providers/trip_providers.dart';
import '../../l10n/localized_text.dart';
import 'trip_listing_sections.dart';

/// Read-only destination for agency accounts opening a shared public trip.
class SharedTripPage extends ConsumerWidget {
  const SharedTripPage({required this.tripId, super.key});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(tripDetailsProvider(tripId));
    return Scaffold(
      appBar: const SafraPageAppBar(title: 'Details', fallbackPath: '/agency'),
      body: trip.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _message(ref, 'Trip details unavailable'),
        data: (Trip? data) => data == null
            ? _message(ref, 'Trip not found')
            : ListView(
                padding: const EdgeInsets.all(SafraSpacing.screen),
                children: tripListingSections(context, data),
              ),
      ),
    );
  }

  Widget _message(WidgetRef ref, String message) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LocalizedText(message),
        TextButton(
          onPressed: () => ref.invalidate(tripDetailsProvider(tripId)),
          child: const LocalizedText('Retry'),
        ),
      ],
    ),
  );
}
