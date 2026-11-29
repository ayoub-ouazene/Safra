import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_typography.dart';

abstract final class AgencyDesign {
  static const pagePadding = EdgeInsets.fromLTRB(20, 16, 20, 24);
  static const surface = SafraColors.surface;
  static const canvas = SafraColors.background;
  static const text = SafraColors.ink;
  static const muted = SafraColors.muted;
  static const primary = SafraColors.primary;
  static const warning = SafraColors.goldenYellow;
  static const danger = Color(0xFFB85A5A);
  static const border = SafraColors.line;
  static const cardRadius = BorderRadius.all(Radius.circular(12));
  static const controlRadius = BorderRadius.all(Radius.circular(10));
  static const smallRadius = BorderRadius.all(Radius.circular(8));
  static const shadow = <BoxShadow>[
    BoxShadow(color: Color(0x12000000), blurRadius: 14, offset: Offset(0, 4)),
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
    this.centerTitle = true,
    super.key,
  });

  final String title;
  final Widget body;
  final int? currentIndex;
  final bool showBack;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AgencyDesign.surface,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(66),
        child: AgencyTopBar(
          title: title,
          showBack: showBack,
          actions: actions,
          centerTitle: centerTitle,
        ),
      ),
      body: SafeArea(top: false, child: body),
      bottomNavigationBar: currentIndex == null
          ? null
          : AgencyBottomBar(currentIndex: currentIndex!),
      floatingActionButton: floatingActionButton,
    );
  }
}

class AgencyTopBar extends StatelessWidget {
  const AgencyTopBar({
    required this.title,
    required this.showBack,
    required this.actions,
    required this.centerTitle,
    super.key,
  });

  final String title;
  final bool showBack;
  final List<Widget> actions;
  final bool centerTitle;

  @override
  Widget build(BuildContext context) {
    final titleWidget = Text(
      title,
      style: SafraTypography.cardTitle.copyWith(
        fontSize: 18,
        color: AgencyDesign.text,
      ),
      overflow: TextOverflow.ellipsis,
    );
    return Container(
      color: AgencyDesign.surface,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: showBack
                ? IconButton(
                    tooltip: 'Back',
                    padding: EdgeInsets.zero,
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_ios_new, size: 19),
                  )
                : null,
          ),
          if (centerTitle)
            Expanded(child: Center(child: titleWidget))
          else
            Expanded(child: titleWidget),
          SizedBox(
            width: actions.isEmpty ? 44 : null,
            child: actions.isEmpty
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: actions),
          ),
        ],
      ),
    );
  }
}

class AgencyBottomBar extends StatelessWidget {
  const AgencyBottomBar({required this.currentIndex, super.key});

  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    const destinations = [
      (Icons.home_outlined, Icons.home, 'Home', '/agency'),
      (Icons.map_outlined, Icons.map, 'Expedition', '/agency/trips'),
      (
        Icons.notifications_none,
        Icons.notifications,
        'Alerts',
        '/agency/alerts',
      ),
      (Icons.person_outline, Icons.person, 'Profile', '/agency/profile'),
    ];
    return Container(
      height: 70,
      decoration: const BoxDecoration(
        color: AgencyDesign.surface,
        border: Border(top: BorderSide(color: AgencyDesign.border)),
      ),
      child: Row(
        children: [
          for (var index = 0; index < destinations.length; index++)
            Expanded(
              child: _BottomBarItem(
                icon: destinations[index].$1,
                activeIcon: destinations[index].$2,
                label: destinations[index].$3,
                selected: index == currentIndex,
                onTap: () => context.go(destinations[index].$4),
              ),
            ),
        ],
      ),
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AgencyDesign.primary : AgencyDesign.muted;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, color: color, size: 21),
            const SizedBox(height: 3),
            Text(
              label,
              style: SafraTypography.caption.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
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
    this.padding = const EdgeInsets.all(16),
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
        boxShadow: color == AgencyDesign.surface ? AgencyDesign.shadow : null,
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
              Text(label),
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
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: AgencyDesign.primary,
          side: const BorderSide(color: AgencyDesign.primary),
          shape: const RoundedRectangleBorder(
            borderRadius: AgencyDesign.controlRadius,
          ),
          textStyle: SafraTypography.button,
        ),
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
        Expanded(child: Text(title, style: SafraTypography.sectionHeading)),
        ?action,
      ],
    );
  }
}

class AgencyStatusPill extends StatelessWidget {
  const AgencyStatusPill({
    required this.label,
    this.tone = AgencyStatusTone.neutral,
    super.key,
  });

  final String label;
  final AgencyStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      AgencyStatusTone.success => AgencyDesign.primary,
      AgencyStatusTone.warning => AgencyDesign.warning,
      AgencyStatusTone.danger => AgencyDesign.danger,
      AgencyStatusTone.neutral => AgencyDesign.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: const BorderRadius.all(Radius.circular(7)),
      ),
      child: Text(
        label,
        style: SafraTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

enum AgencyStatusTone { success, warning, danger, neutral }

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
        hintText: hintText,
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
          Text(
            value,
            style: SafraTypography.pageTitle.copyWith(
              fontSize: 26,
              color: AgencyDesign.text,
            ),
          ),
          const SizedBox(height: 3),
          Text(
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
                  Text(
                    title,
                    style: SafraTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle!, style: SafraTypography.caption),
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
