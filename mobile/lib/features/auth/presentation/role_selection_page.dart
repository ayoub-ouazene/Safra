import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_typography.dart';
import 'auth_shell.dart';

class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({super.key});

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  bool _travelerSelected = true;

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Account Type',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Choose your Safra role',
            style: SafraTypography.pageTitle,
          ),
          const SizedBox(height: 8),
          const Text(
            'Select how you will participate in domestic trips.',
            style: SafraTypography.body,
          ),
          const SizedBox(height: 24),
          _RoleCard(
            title: 'Traveler',
            description: 'Discover curated trips, submit registration requests for family and friends, track booking status, and follow announcements.',
            selected: _travelerSelected,
            onTap: () => setState(() => _travelerSelected = true),
          ),
          const SizedBox(height: 12),
          _RoleCard(
            title: 'Travel Agency / Organizer',
            description: 'Publish domestic trips, build customized registration forms, review participant requests, and communicate official updates.',
            selected: !_travelerSelected,
            onTap: () => setState(() => _travelerSelected = false),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => context.push(
              _travelerSelected ? '/auth/login/traveler' : '/auth/login/agency',
            ),
            child: Text(
              _travelerSelected ? 'Continue as Traveler' : 'Continue as Agency',
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SafraColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? SafraColors.primary : SafraColors.line,
              width: selected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: SafraTypography.cardTitle.copyWith(
                        color: selected ? SafraColors.primary : SafraColors.ink,
                      ),
                    ),
                  ),
                  if (selected)
                    const Text(
                      'Selected',
                      style: TextStyle(
                        color: SafraColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: SafraColors.muted),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(description, style: SafraTypography.secondary),
            ],
          ),
        ),
      ),
    );
  }
}
