import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/notifications/push_controller.dart';
import '../../l10n/localized_text.dart';
import 'feedback/async_state_widgets.dart';

class PushSettingTile extends ConsumerWidget {
  const PushSettingTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(pushControllerProvider);
    final subtitle = controller.permissionBlocked
        ? 'Notifications are blocked. Enable them in your device settings.'
        : controller.registrationPending
        ? 'This device could not be registered yet. Safra will retry when connected.'
        : 'Receive reservation and trip updates on this device.';
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: const LocalizedText('Push notifications'),
      subtitle: LocalizedText(subtitle),
      value: controller.enabled,
      onChanged: controller.available && !controller.busy
          ? (value) async {
              final result = await controller.setEnabled(value);
              if (!context.mounted) return;
              final message = switch (result) {
                PushToggleResult.permissionDenied => 'Notifications are blocked. Enable them in your device settings.',
                PushToggleResult.failed => 'This device could not be registered yet. Safra will retry when connected.',
                _ => null,
              };
              if (message != null) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SafraFeedback.error(message));
              }
            }
          : null,
    );
  }
}
