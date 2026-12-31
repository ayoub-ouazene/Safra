import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../l10n/localized_text.dart';
import 'profile_photo_editor.dart';

class ProfileIdentityCard extends StatelessWidget {
  const ProfileIdentityCard({
    required this.name,
    required this.email,
    required this.assetId,
    required this.onEdit,
    this.agency = false,
    super.key,
  });
  final String name;
  final String email;
  final String? assetId;
  final bool agency;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: Material(
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: [Color(0xff0b504a), SafraColors.primary],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 6),
            child: Column(
              children: [
                Row(
                  children: [
                    ProfilePhotoEditor(
                      agency: agency,
                      radius: 32,
                      assetId: assetId,
                      fallback: Icon(
                        agency ? Icons.business_outlined : Icons.person_outline,
                        color: SafraColors.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LocalizedText(
                            name,
                            translate: false,
                            style: SafraTypography.sectionHeading.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            email,
                            textDirection: TextDirection.ltr,
                            style: SafraTypography.secondary.copyWith(
                              color: SafraColors.sage,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: Color(0x40ffffff)),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const LocalizedText('Change information'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
