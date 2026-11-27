import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';

class FilterPage extends StatefulWidget {
  const FilterPage({super.key});

  @override
  State<FilterPage> createState() => _FilterPageState();
}

class _FilterPageState extends State<FilterPage> {
  String departure = '16 - Algiers';
  String duration = '2–3 Days';
  String category = 'Sahara';
  String pricing = 'Low';
  String sorting = 'Recommended by Safra';

  String get departureCode => departure.substring(0, 2);

  int? get durationDays => switch (duration) {
    '1 Day' => 1,
    '2–3 Days' => 3,
    '4+ Days' => 4,
    _ => null,
  };

  String get categoryCode =>
      const {
        'Sahara': 'sahara',
        'Coast': 'beach',
        'Mountains': 'hiking',
        'Culture': 'cultural',
      }[category] ??
      'others';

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
          const SafraPageHeader(title: 'Filter Trips', showBack: true),
          const SizedBox(height: 16),
          _FilterSection(
            title: 'Departure Wilaya',
            children: ['16 - Algiers', '31 - Oran', '25 - Constantine']
                .map(
                  (value) => _Choice(
                    label: value,
                    selected: departure == value,
                    onTap: () => setState(() => departure = value),
                  ),
                )
                .toList(),
          ),
          _FilterSection(
            title: 'Duration',
            children: ['1 Day', '2–3 Days', '4+ Days']
                .map(
                  (value) => _Choice(
                    label: value,
                    selected: duration == value,
                    onTap: () => setState(() => duration = value),
                  ),
                )
                .toList(),
          ),
          _FilterSection(
            title: 'Category',
            children: ['Sahara', 'Coast', 'Mountains', 'Culture']
                .map(
                  (value) => _Choice(
                    label: value,
                    selected: category == value,
                    onTap: () => setState(() => category = value),
                  ),
                )
                .toList(),
          ),
          _FilterSection(
            title: 'Pricing',
            children: ['Low', 'Medium', 'High']
                .map(
                  (value) => _Choice(
                    label: value,
                    selected: pricing == value,
                    onTap: () => setState(() => pricing = value),
                  ),
                )
                .toList(),
          ),
          const Text('Sort Trips', style: SafraTypography.cardTitle),
          const SizedBox(height: 8),
          ...[
            'Recommended by Safra',
            'Price: Lowest First',
            'Earliest Departure Date',
            'Most Remaining Places',
          ].map((value) {
            final selected = sorting == value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => setState(() => sorting = value),
                borderRadius: SafraShapes.cardRadius,
                child: SafraSurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  color: selected ? SafraColors.sage : SafraColors.surface,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          value,
                          style: SafraTypography.body.copyWith(
                            color: selected
                                ? SafraColors.primary
                                : SafraColors.ink,
                          ),
                        ),
                      ),
                      if (selected)
                        const Icon(
                          Icons.check,
                          color: SafraColors.primary,
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => context.go(
              Uri(
                path: '/traveler/search-results',
                queryParameters: {
                  'departure': departureCode,
                  if (durationDays != null) 'duration': '$durationDays',
                  'category': categoryCode,
                  'sorting': sorting,
                },
              ).toString(),
            ),
            child: const Text('Apply Filters (24 Trips)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => setState(() {
              departure = '16 - Algiers';
              duration = '2–3 Days';
              category = 'Sahara';
              pricing = 'Low';
              sorting = 'Recommended by Safra';
            }),
            child: const Text('Reset All Filters'),
          ),
        ],
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: SafraTypography.cardTitle),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: children),
      ],
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? SafraColors.primary : SafraColors.surface,
        borderRadius: SafraShapes.badgeRadius,
        border: Border.all(
          color: selected ? SafraColors.primary : SafraColors.line,
        ),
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
