import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/api_providers.dart';
import '../../providers/notification_providers.dart';
import '../../providers/profile_providers.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/reservation_detail_providers.dart';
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
    try {
      final push = ref.read(pushControllerProvider);
      await push.signOut();
      await ref
          .read(authRepositoryProvider)
          .logout(
            localOnly: !ref.read(connectivityServiceProvider).canUseBackend,
          );
      ref.invalidate(identityProvider);
      ref.invalidate(travelerProfileProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(myReservationsProvider);
      ref.invalidate(reservationDetailsProvider);
    } catch (_) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          SafraFeedback.error(
            'Could not finish server sign-out. Check your connection.',
          ),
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
