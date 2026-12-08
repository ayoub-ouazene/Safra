import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/locale_controller.dart';
import '../../l10n/l10n.dart';

class LanguageSettingTile extends ConsumerWidget {
  const LanguageSettingTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected =
        ref.watch(localeControllerProvider)?.languageCode ?? 'device';
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.language),
      title: Text(l10n.language),
      trailing: DropdownButton<String>(
        value: selected,
        underline: const SizedBox.shrink(),
        items: [
          DropdownMenuItem(
            value: 'device',
            child: Text(l10n.useDeviceLanguage),
          ),
          DropdownMenuItem(value: 'en', child: Text(l10n.english)),
          DropdownMenuItem(value: 'fr', child: Text(l10n.french)),
          DropdownMenuItem(value: 'ar', child: Text(l10n.arabic)),
        ],
        onChanged: (code) {
          if (code != null) {
            final controller = ref.read(localeControllerProvider.notifier);
            if (code == 'device') {
              controller.useDeviceLanguage();
            } else {
              controller.setLanguage(code);
            }
          }
        },
      ),
    );
  }
}
