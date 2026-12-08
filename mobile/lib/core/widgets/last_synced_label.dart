import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/offline_cache_providers.dart';
import '../theme/safra_typography.dart';
import '../../l10n/l10n.dart';

class LastSyncedLabel extends ConsumerWidget {
  const LastSyncedLabel({required this.scope, super.key});
  final CacheScopeKey scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timestamp = ref.watch(lastSyncedProvider(scope)).valueOrNull;
    if (timestamp == null) return const SizedBox(height: 18);
    final local = timestamp.toLocal();
    final now = DateTime.now();
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    final day =
        local.year == now.year &&
            local.month == now.month &&
            local.day == now.day
        ? context.l10n.integrationToday
        : '${local.day}/${local.month}/${local.year}';
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 18),
      child: Text(
        context.l10n.integrationLastSynced(day, time),
        style: SafraTypography.caption,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
