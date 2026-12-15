import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/dependencies.dart';
import '../../features/notifications/push_controller.dart';
import '../../l10n/localized_text.dart';
import 'feedback/async_state_widgets.dart';

class PushSettingTile extends StatelessWidget {
  const PushSettingTile({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.read<AppServices>().push;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _tile(context, controller),
    );
  }

  Widget _tile(BuildContext context, PushController controller) {
    final subtitle = controller.permissionBlocked
        ? 'Notifications are blocked. Enable them in your device settings.'
        : controller.registrationPending
        ? 'Setting up notifications. Safra will retry automatically.'
        : 'Receive reservation and trip updates on this device.';
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: const LocalizedText('Push notifications'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalizedText(subtitle),
          if (controller.permissionBlocked)
            TextButton(
              onPressed: controller.openNotificationSettings,
              child: const LocalizedText('Device settings'),
            ),
        ],
      ),
      value: controller.enabled,
      onChanged: controller.available && !controller.busy
          ? (value) async {
              final result = await controller.setEnabled(value);
              if (!context.mounted) return;
              final message = switch (result) {
                PushToggleResult.permissionDenied => 'Notifications are blocked. Enable them in your device settings.',
                PushToggleResult.failed =>
                  'Could not update notification settings. Try again.',
                PushToggleResult.pending => null,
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
