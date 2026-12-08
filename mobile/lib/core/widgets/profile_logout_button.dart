import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../../providers/api_providers.dart';
import '../../core/network/connectivity_service.dart';
import '../../features/notifications/push_controller.dart';
import 'feedback/async_state_widgets.dart';

class ProfileLogoutButton extends ConsumerStatefulWidget {
  const ProfileLogoutButton({super.key, this.enabled = true});
  final bool enabled;
  @override
  ConsumerState<ProfileLogoutButton> createState() =>
      _ProfileLogoutButtonState();
}

class _ProfileLogoutButtonState extends ConsumerState<ProfileLogoutButton> {
  bool _busy = false;

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const LocalizedText('Log out of Safra?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const LocalizedText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const LocalizedText('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final auth = ref.read(authRepositoryProvider);
    final connection = ref.read(connectivityServiceProvider);
    try {
      try {
        await ref.read(pushControllerProvider).signOut();
      } catch (error) {
        // Push cleanup is best effort; account logout must still proceed.
        debugPrint('Push sign-out cleanup failed: ${error.runtimeType}');
      }
      await auth.logout(localOnly: !connection.canUseBackend);
    } on ApiException {
      if (messenger.mounted) {
        messenger.showSnackBar(
          SafraFeedback.error(
            'Could not finish server sign-out. Check your connection.',
          ),
        );
      }
    } catch (_) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          SafraFeedback.error('The request could not be completed.'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: !widget.enabled || _busy ? null : _logout,
    child: LocalizedText(_busy ? 'Signing out...' : 'Log Out'),
  );
}
