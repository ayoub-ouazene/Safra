import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../providers/api_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_config.dart';
import '../../providers/profile_providers.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) =>
      const ProviderScope(child: _ProfilePageContent());
}

class _ProfilePageContent extends ConsumerStatefulWidget {
  const _ProfilePageContent();

  @override
  ConsumerState<_ProfilePageContent> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<_ProfilePageContent> {
  String language = 'English';
  bool editing = false;
  late final TextEditingController nameController;
  late final TextEditingController cityController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    cityController = TextEditingController();
  }

  @override
  void dispose() {
    nameController.dispose();
    cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final identity = ref.watch(identityProvider);
    final profile = ref.watch(travelerProfileProvider);
    final live = ApiConfig.useApi && identity.hasValue && profile.hasValue;
    final fullName = live ? profile.value!.fullName : 'Amina Benali';
    final email = live ? identity.value!.email : 'amina.benali@gmail.com';
    final home = live
        ? '${profile.value!.homeWilayaCode ?? '—'}${profile.value!.homeCity == null ? '' : ' · ${profile.value!.homeCity}'}'
        : '16 - Algiers';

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fullName, style: SafraTypography.pageTitle),
                const SizedBox(height: 5),
                Text(email, style: SafraTypography.secondary),
                const SizedBox(height: 5),
                Text(
                  'Departure Base: $home',
                  style: const TextStyle(
                    fontSize: 13,
                    color: SafraColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (editing) ...[
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cityController,
              decoration: const InputDecoration(labelText: 'Home city'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                if (ApiConfig.useApi) {
                  await ref
                      .read(profileRepositoryProvider)
                      .updateTravelerProfile(
                        fullName: nameController.text.trim(),
                        homeCity: cityController.text.trim(),
                      );
                  ref.invalidate(travelerProfileProvider);
                }
                if (mounted) setState(() => editing = false);
              },
              child: const Text('Save profile'),
            ),
          ] else
            OutlinedButton(
              onPressed: () {
                nameController.text = fullName;
                cityController.text = profile.value?.homeCity ?? '';
                setState(() => editing = true);
              },
              child: const Text('Edit profile'),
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
          OutlinedButton(
            onPressed: () async {
              if (ApiConfig.useApi) {
                await ref.read(authRepositoryProvider).logout();
              }
              if (context.mounted) context.go('/');
            },
            child: const Text('Log Out'),
          ),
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
