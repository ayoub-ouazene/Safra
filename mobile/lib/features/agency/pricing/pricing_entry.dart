import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/widgets/safra_surface_card.dart';
import '../../../l10n/l10n.dart';
import '../agency_provider.dart';
import 'pricing_repository.dart';

/// Simple agencies never see an upsell, placeholder, or calculator entry.
class PricingCalculatorEntry extends ConsumerStatefulWidget {
  const PricingCalculatorEntry({super.key});
  @override
  ConsumerState<PricingCalculatorEntry> createState() =>
      _PricingCalculatorEntryState();
}

class _PricingCalculatorEntryState extends ConsumerState<PricingCalculatorEntry>
    with WidgetsBindingObserver {
  Timer? _expiry;
  ProPricingAccess? _scheduled;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _expiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(pricingAccessProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(agencyProfileProvider).valueOrNull?.planTier != 'pro') {
      return const SizedBox.shrink();
    }
    final accessState = ref.watch(pricingAccessProvider);
    final access = accessState.hasError ? null : accessState.valueOrNull;
    if (!identical(_scheduled, access)) {
      _scheduled = access;
      _expiry?.cancel();
      final deadline = access?.deadline;
      if (deadline != null && deadline.isAfter(DateTime.now())) {
        _expiry = Timer(deadline.difference(DateTime.now()), () {
          if (mounted) setState(() {});
        });
      }
    }
    if (access == null || !access.isActive) return const SizedBox.shrink();
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SafraSurfaceCard(
        color: SafraColors.sage,
        onTap: () async {
          await context.push('/agency/pricing');
          if (mounted) ref.invalidate(pricingAccessProvider);
        },
        child: Row(
          children: [
            const Icon(
              Icons.calculate_outlined,
              color: SafraColors.primary,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.pricingEntry,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: SafraColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.pricingEntryHint,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SafraColors.successText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'PRO',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: SafraColors.primary,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              color: SafraColors.primary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
