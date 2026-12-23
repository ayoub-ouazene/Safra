import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/safra_colors.dart';
import '../../l10n/l10n.dart';

/// Accepts Algerian numbers entered in local or international form.
/// Returns null instead of opening a malformed phone or WhatsApp URL.
String? contactPhoneE164(String? value) {
  if (value == null) return null;
  final compact = value.replaceAll(RegExp(r'[\s()-]'), '');
  final international = compact.startsWith('00213')
      ? '+${compact.substring(2)}'
      : compact.startsWith('0')
      ? '+213${compact.substring(1)}'
      : compact;
  return RegExp(r'^\+213[567]\d{8}$').hasMatch(international)
      ? international
      : null;
}

class ContactActions extends StatelessWidget {
  const ContactActions({required this.phone, this.compact = false, super.key});

  final String? phone;
  final bool compact;

  Future<void> _open(BuildContext context, Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Show the same actionable feedback when no compatible app is available.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.contactOpenFailed)));
  }

  @override
  Widget build(BuildContext context) {
    final number = contactPhoneE164(phone);
    if (number == null) return const SizedBox.shrink();
    final call = Uri.parse('tel:$number');
    final whatsapp = Uri.https('wa.me', '/${number.substring(1)}');
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _CompactContactAction(
            tooltip: context.l10n.contactCall,
            icon: Icons.call_outlined,
            onPressed: () => _open(context, call),
          ),
          _CompactContactAction(
            tooltip: context.l10n.contactWhatsApp,
            icon: Icons.chat_bubble_outline_rounded,
            onPressed: () => _open(context, whatsapp),
          ),
        ],
      );
    }
    final style = TextButton.styleFrom(
      foregroundColor: SafraColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(0, 44),
      visualDensity: VisualDensity.compact,
    );
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      children: [
        TextButton.icon(
          style: style,
          onPressed: () => _open(context, call),
          icon: const Icon(Icons.call_outlined, size: 18),
          label: Text(context.l10n.contactCall),
        ),
        TextButton.icon(
          style: style,
          onPressed: () => _open(context, whatsapp),
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
          label: Text(context.l10n.contactWhatsApp),
        ),
      ],
    );
  }
}

class _CompactContactAction extends StatelessWidget {
  const _CompactContactAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: SafraColors.sage,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, size: 17, color: SafraColors.primary),
      ),
      constraints: const BoxConstraints.tightFor(width: 44, height: 44),
      padding: EdgeInsets.zero,
    );
  }
}
