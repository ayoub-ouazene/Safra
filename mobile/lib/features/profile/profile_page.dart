import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String language = 'English';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Traveler Profile'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SafraColors.surface,
              borderRadius: SafraShapes.cardRadius,
              border: const Border.fromBorderSide(SafraShapes.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Amina Benali', style: SafraTypography.pageTitle),
                SizedBox(height: 5),
                Text(
                  'amina.benali@gmail.com',
                  style: SafraTypography.secondary,
                ),
                SizedBox(height: 2),
                Text('+213 550 12 34 56', style: SafraTypography.secondary),
                SizedBox(height: 5),
                Text(
                  'Departure Base: 16 - Algiers',
                  style: TextStyle(fontSize: 13, color: SafraColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Language Preferences', style: SafraTypography.cardTitle),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['English', 'Français', 'العربية']
                .map(
                  (value) => _LanguageChoice(
                    label: value,
                    selected: language == value,
                    onTap: () => setState(() => language = value),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          _SettingsRow(title: 'Notification Settings', trailing: 'Enabled'),
          const SizedBox(height: 10),
          _SettingsRow(title: 'Help & Domestic Travel Terms', trailing: '→'),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: () {}, child: const Text('Log Out')),
        ],
      ),
    );
  }
}

class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: SafraShapes.badgeRadius,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? SafraColors.primary : SafraColors.surface,
        borderRadius: SafraShapes.badgeRadius,
      ),
      child: Text(
        label,
        style: SafraTypography.caption.copyWith(
          color: selected ? SafraColors.surface : SafraColors.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.title, required this.trailing});
  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    decoration: BoxDecoration(
      color: SafraColors.surface,
      borderRadius: SafraShapes.cardRadius,
      border: const Border.fromBorderSide(SafraShapes.border),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: SafraTypography.body),
        Text(
          trailing,
          style: SafraTypography.secondary.copyWith(color: SafraColors.muted),
        ),
      ],
    ),
  );
}
