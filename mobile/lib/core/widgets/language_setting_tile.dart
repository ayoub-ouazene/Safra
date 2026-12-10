import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/locale_controller.dart';
import '../../l10n/l10n.dart';

class LanguageSettingTile extends StatelessWidget {
  const LanguageSettingTile({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<LocaleController, Locale?>(
    builder: (context, locale) {
      final selected = locale?.languageCode ?? 'device';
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
              final controller = context.read<LocaleController>();
              if (code == 'device') {
                controller.useDeviceLanguage();
              } else {
                controller.setLanguage(code);
              }
            }
          },
        ),
      );
    },
  );
}
