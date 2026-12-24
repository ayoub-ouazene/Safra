import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/l10n.dart';

/// The public guide follows the app's selected language, including Arabic RTL.
class SafraGuideTile extends StatelessWidget {
  const SafraGuideTile({super.key});

  Future<void> _open(BuildContext context) async {
    final uri = Uri.https('safra-travel-dz.vercel.app', '/guide', {
      'lang': Localizations.localeOf(context).languageCode,
    });
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Keep the profile usable if no browser can open the guide.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.guideOpenFailed)));
  }

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.help_outline),
    title: Text(context.l10n.uiHowSafraWorks),
    trailing: const Icon(Icons.open_in_new, size: 19),
    onTap: () => _open(context),
  );
}
