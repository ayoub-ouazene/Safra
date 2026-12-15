import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/dependencies.dart';
import '../../l10n/l10n.dart';
import '../network/connectivity_service.dart';
import '../state/load_cubit.dart';
import '../storage/cache_changes.dart';
import '../theme/safra_typography.dart';

class LastSyncedLabel extends StatelessWidget {
  const LastSyncedLabel({required this.scope, super.key});
  final CacheScopeKey scope;

  @override
  Widget build(BuildContext context) {
    final service = context.read<AppServices>().connection;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) => _label(context, service.status),
    );
  }

  Widget _label(BuildContext context, SafraConnection connection) {
    if (connection != SafraConnection.offline &&
        connection != SafraConnection.backendUnavailable) {
      return const SizedBox.shrink();
    }
    return LoadView<DateTime?>(
      key: ValueKey(scope),
      collection: CacheChanges.timestamps,
      accountScoped: !scope.isPublic,
      fetch: () => context.read<AppServices>().lastSynced(scope),
      builder: (context, state) => _time(context, state.value),
    );
  }

  Widget _time(BuildContext context, DateTime? timestamp) {
    if (timestamp == null) return const SizedBox.shrink();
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
