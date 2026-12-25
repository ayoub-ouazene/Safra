import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client_provider.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../l10n/l10n.dart';
import '../../providers/offline_cache_providers.dart';

class ReminderSettingsTile extends StatelessWidget {
  const ReminderSettingsTile({super.key});
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.tips_and_updates_outlined),
    title: Text(context.l10n.reminderSettingsTitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: () {
      final path = GoRouterState.of(context).uri.path;
      context.push(
        path.startsWith('/agency')
            ? '/agency/reminders'
            : '/traveler/reminders',
      );
    },
  );
}

class ReminderSettingsPage extends ConsumerStatefulWidget {
  const ReminderSettingsPage({super.key});
  @override
  ConsumerState<ReminderSettingsPage> createState() =>
      _ReminderSettingsPageState();
}

class _ReminderSettingsPageState extends ConsumerState<ReminderSettingsPage> {
  Map<String, dynamic>? _settings;
  bool _failed = false;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final response = await ref
          .read(apiClientProvider)
          .get('/me/reminders/preferences');
      if (mounted) {
        setState(
          () => _settings = Map<String, dynamic>.from(response.data as Map),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _save(String key, bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final response = await ref
          .read(apiClientProvider)
          .patch('/me/reminders/preferences', data: {key: value});
      if (mounted) {
        setState(
          () => _settings = Map<String, dynamic>.from(response.data as Map),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.reminderSettingsFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final traveler = ref.watch(offlineAccountProvider)?.role == 'traveler';
    return Scaffold(
      appBar: SafraPageAppBar(title: l10n.reminderPageTitle),
      body: _settings == null
          ? Center(
              child: _failed
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.reminderSettingsFailed,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        TextButton(
                          onPressed: _load,
                          child: Text(l10n.reminderRetry),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  l10n.reminderSettingsIntro,
                  style: SafraTypography.secondary,
                ),
                const SizedBox(height: 20),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.reminderTipsLabel),
                  subtitle: Text(l10n.reminderTipsDescription),
                  value: _settings!['tips_enabled'] == true,
                  onChanged: _saving
                      ? null
                      : (value) => _save('tips_enabled', value),
                ),
                const Divider(),
                if (!traveler) ...[
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.reminderOffersLabel),
                    subtitle: Text(l10n.reminderOffersDescription),
                    value: _settings!['offers_enabled'] == true,
                    onChanged: _saving
                        ? null
                        : (value) => _save('offers_enabled', value),
                  ),
                  const Divider(),
                ],
                if (traveler) ...[
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.reminderDiscoveryLabel),
                    subtitle: Text(l10n.reminderDiscoveryDescription),
                    value: _settings!['discovery_push_enabled'] == true,
                    onChanged: _saving
                        ? null
                        : (value) => _save('discovery_push_enabled', value),
                  ),
                  const Divider(),
                ],
                const SizedBox(height: 12),
                Text(
                  l10n.reminderOperationalNotice,
                  style: SafraTypography.caption.copyWith(
                    color: SafraColors.muted,
                  ),
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: 28),
                  TextButton.icon(
                    onPressed: () => context.push('/reminder-preview'),
                    icon: const Icon(Icons.science_outlined),
                    label: Text(l10n.reminderPreviewTitle),
                  ),
                ],
              ],
            ),
    );
  }
}
