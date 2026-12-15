import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/dependencies.dart';
import '../../app/session_cubit.dart';
import '../../l10n/localized_text.dart';
import 'feedback/async_state_widgets.dart';

class ProfileLogoutButton extends StatefulWidget {
  const ProfileLogoutButton({super.key, this.enabled = true});
  final bool enabled;
  @override
  State<ProfileLogoutButton> createState() => _ProfileLogoutButtonState();
}

class _ProfileLogoutButtonState extends State<ProfileLogoutButton> {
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
    final services = context.read<AppServices>();
    try {
      await context.read<SessionCubit>().logout(
        detachDevice: services.push.signOut,
        localOnly: !services.connection.canUseBackend,
      );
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
