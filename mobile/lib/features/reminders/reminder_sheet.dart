import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../l10n/l10n.dart';
import 'reminder_message.dart';

IconData reminderIcon(String key) => switch (key) {
  'push_opt_in' => Icons.notifications_active_outlined,
  'agency_checkin' => Icons.qr_code_scanner_rounded,
  'traveler_ticket' => Icons.confirmation_number_outlined,
  'agency_memories' || 'traveler_memories' => Icons.photo_library_outlined,
  'agency_verification' => Icons.verified_user_outlined,
  'agency_forms' => Icons.dynamic_form_outlined,
  'agency_sharing' => Icons.ios_share_rounded,
  'traveler_companions' => Icons.group_add_outlined,
  'agency_pro' || 'agency_pro_expiry' => Icons.workspace_premium_outlined,
  _ => Icons.explore_outlined,
};

Future<String?> showReminderSheet(
  BuildContext context,
  ReminderMessage message, {
  required Future<bool> Function() onShown,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : null,
  routeSettings: const RouteSettings(name: '/reminder-overlay'),
  builder: (_) => ReminderSheet(message: message, onShown: onShown),
);

class ReminderSheet extends StatefulWidget {
  const ReminderSheet({
    required this.message,
    required this.onShown,
    super.key,
  });
  final ReminderMessage message;
  final Future<bool> Function() onShown;
  @override
  State<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<ReminderSheet> {
  bool _ready = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final accepted = await widget.onShown();
      if (!mounted) return;
      if (!accepted) {
        Navigator.of(context).pop('abandoned');
        return;
      }
      setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final l10n = context.l10n;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .86,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: SafraColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              10,
              24,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: SafraColors.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: SafraColors.sage,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        reminderIcon(message.campaignId),
                        color: SafraColors.primary,
                        size: 29,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        message.isTest
                            ? l10n.reminderTestBadge
                            : l10n.reminderSafraTip,
                        style: SafraTypography.caption.copyWith(
                          color: SafraColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.reminderClose,
                      onPressed: () => Navigator.pop(context, 'snoozed'),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: SafraColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Text(message.title, style: SafraTypography.pageTitle),
                if (message.contextLabel?.isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  Text(
                    message.contextLabel!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: SafraTypography.cardTitle.copyWith(
                      color: SafraColors.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  message.body,
                  style: SafraTypography.secondary.copyWith(height: 1.65),
                ),
                if (message.isTest) ...[
                  const SizedBox(height: 14),
                  Text(
                    l10n.reminderPreviewNotice,
                    style: SafraTypography.caption,
                  ),
                ],
                const SizedBox(height: 26),
                FilledButton.icon(
                  onPressed: _ready
                      ? () => Navigator.pop(context, 'clicked')
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                  label: Text(message.actionLabel, textAlign: TextAlign.center),
                ),
                const SizedBox(height: 6),
                OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _ready
                          ? () => Navigator.pop(context, 'snoozed')
                          : null,
                      child: Text(
                        l10n.reminderLater,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    TextButton(
                      onPressed: _ready
                          ? () => Navigator.pop(context, 'never_again')
                          : null,
                      style: TextButton.styleFrom(
                        foregroundColor: SafraColors.muted,
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: Text(
                        l10n.reminderNeverAgain,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
