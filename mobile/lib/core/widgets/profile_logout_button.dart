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
    final container = ProviderScope.containerOf(context, listen: false);
    final push = ref.read(pushControllerProvider);
    final auth = ref.read(authRepositoryProvider);
    final localOnly = !ref.read(connectivityServiceProvider).canUseBackend;
    try {
      await push.signOut();
      await auth.logout(localOnly: localOnly);
      // The route may have removed this button as soon as the session cleared.
      container.invalidate(identityProvider);
      container.invalidate(travelerProfileProvider);
      container.invalidate(notificationsProvider);
      container.invalidate(myReservationsProvider);
      container.invalidate(reservationDetailsProvider);
    } catch (_) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          SafraFeedback.error(
            'Could not sign out on this device. Please try again.',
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
