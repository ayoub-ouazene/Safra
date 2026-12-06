import '../../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/safra_bottom_bar.dart';
import '../../../core/widgets/safra_page_header.dart';
import '../../../l10n/translation_lookup.dart';

abstract final class AgencyDesign {
  static const pagePadding = EdgeInsets.fromLTRB(20, 16, 20, 24);
  static const surface = SafraColors.surface;
  static const canvas = SafraColors.background;
  static const text = SafraColors.ink;
  static const muted = SafraColors.muted;
  static const primary = SafraColors.primary;
  static const warning = SafraColors.goldenYellow;
  static const danger = SafraColors.error;
  static const border = SafraColors.line;
  static const cardRadius = BorderRadius.all(Radius.circular(12));
  static const controlRadius = BorderRadius.all(Radius.circular(10));
  static const smallRadius = BorderRadius.all(Radius.circular(8));
  static const shadow = <BoxShadow>[
    BoxShadow(color: Color(0x10000000), blurRadius: 12, offset: Offset(0, 3)),
  ];
}

class AgencyPageScaffold extends StatelessWidget {
  const AgencyPageScaffold({
    required this.title,
    required this.body,
    this.currentIndex,
    this.showBack = true,
    this.actions = const [],
    this.floatingActionButton,
    super.key,
  });

  final String title;
  final Widget body;
  final int? currentIndex;
  final bool showBack;
  final List<Widget> actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AgencyDesign.surface,
      appBar: AgencyTopBar(title: title, showBack: showBack, actions: actions),
      body: SafeArea(top: false, child: body),
      bottomNavigationBar: currentIndex == null
          ? null
          : AgencyBottomBar(currentIndex: currentIndex!),
      floatingActionButton: floatingActionButton,
    );
  }
}

class AgencyTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AgencyTopBar({
    required this.title,
    this.showBack = true,
    this.actions = const [],
    this.onBack,
    super.key,
  });

  final String title;
  final bool showBack;
  final List<Widget> actions;
  final VoidCallback? onBack;

  @override
  Size get preferredSize =>
      const Size.fromHeight(SafraSpacing.md + SafraPageHeader.height);

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        SafraSpacing.screen,
        SafraSpacing.md,
        SafraSpacing.screen,
        0,
      ),
      child: SafraPageHeader(
        title: title,
        showBack: showBack,
        actions: actions,
        onBack:
            onBack ??
            (() => context.canPop() ? context.pop() : context.go('/agency')),
      ),
    ),
  );
}

class AgencyBottomBar extends StatelessWidget {
  const AgencyBottomBar({required this.currentIndex, super.key});

  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    const destinations = [
      (Icons.home_outlined, Icons.home, 'Home', '/agency'),
      (Icons.map_outlined, Icons.map, 'Trips', '/agency/trips'),
      (
        Icons.notifications_none,
        Icons.notifications,
        'Alerts',
        '/agency/alerts',
      ),
      (Icons.person_outline, Icons.person, 'Profile', '/agency/profile'),
    ];
    return SafraBottomBar(
      selectedIndex: currentIndex,
      onDestinationSelected: (index) => context.go(destinations[index].$4),
      destinations: [
        for (final (icon, selectedIcon, label, _) in destinations)
          NavigationDestination(
            icon: Icon(icon),
            selectedIcon: Icon(selectedIcon),
            label: translateUi(context, label),
          ),
      ],
    );
  }
}

class AgencyPageBody extends StatelessWidget {
  const AgencyPageBody({
    required this.child,
    this.padding = AgencyDesign.pagePadding,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      child: child,
    );
  }
}

class AgencyCard extends StatelessWidget {
  const AgencyCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = AgencyDesign.surface,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: AgencyDesign.cardRadius,
        border: Border.all(color: AgencyDesign.border),
      ),
      child: child,
    );
  }
}

class AgencyPrimaryButton extends StatelessWidget {
  const AgencyPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              LocalizedText(label),
            ],
          );
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AgencyDesign.primary,
          foregroundColor: Colors.white,
          shape: const RoundedRectangleBorder(
            borderRadius: AgencyDesign.controlRadius,
          ),
          textStyle: SafraTypography.button,
        ),
        child: child,
      ),
    );
  }
}

class AgencyOutlineButton extends StatelessWidget {
  const AgencyOutlineButton({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 18),
        label: LocalizedText(label),
      ),
    );
  }
}

class AgencySectionHeading extends StatelessWidget {
  const AgencySectionHeading({required this.title, this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: LocalizedText(title, style: SafraTypography.sectionHeading),
        ),
        ?action,
      ],
    );
  }
}

class AgencySearchField extends StatelessWidget {
  const AgencySearchField({
    required this.hintText,
    required this.onChanged,
    super.key,
  });

  final String hintText;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: translateUi(context, hintText),
        prefixIcon: const Icon(Icons.search, size: 20),
        filled: true,
        fillColor: AgencyDesign.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        border: const OutlineInputBorder(
          borderRadius: AgencyDesign.controlRadius,
          borderSide: BorderSide(color: AgencyDesign.border),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AgencyDesign.controlRadius,
          borderSide: BorderSide(color: AgencyDesign.border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AgencyDesign.controlRadius,
          borderSide: BorderSide(color: AgencyDesign.primary),
        ),
      ),
    );
  }
}

class AgencyMetricTile extends StatelessWidget {
  const AgencyMetricTile({required this.value, required this.label, super.key});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalizedText(
            value,
            style: SafraTypography.pageTitle.copyWith(
              fontSize: 26,
              color: AgencyDesign.text,
            ),
          ),
          const SizedBox(height: 3),
          LocalizedText(
            label,
            style: SafraTypography.caption.copyWith(color: AgencyDesign.muted),
          ),
        ],
      ),
    );
  }
}

class AgencyActionRow extends StatelessWidget {
  const AgencyActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 21, color: AgencyDesign.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LocalizedText(
                    title,
                    style: SafraTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    LocalizedText(subtitle!, style: SafraTypography.caption),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: AgencyDesign.muted,
            ),
          ],
        ),
      ),
    );
  }
}
