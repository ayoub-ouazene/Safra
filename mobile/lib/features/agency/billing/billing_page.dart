import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/safra_page_header.dart';
import '../../../core/widgets/safra_surface_card.dart';
import '../../../l10n/l10n.dart';
import '../../../providers/offline_cache_providers.dart';
import '../agency_provider.dart';
import 'billing_repository.dart';

class AgencyBillingPage extends ConsumerStatefulWidget {
  const AgencyBillingPage({super.key});

  @override
  ConsumerState<AgencyBillingPage> createState() => _AgencyBillingPageState();
}

class _AgencyBillingPageState extends ConsumerState<AgencyBillingPage>
    with WidgetsBindingObserver {
  BillingStatus? _status;
  bool _loading = true;
  bool _busy = false;
  bool _refreshing = false;
  String _period = 'monthly';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load(reconcile: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load(reconcile: true);
  }

  Future<void> _load({bool reconcile = false}) async {
    if (_busy || _refreshing) return;
    _refreshing = true;
    setState(() => _loading = true);
    try {
      final value = await ref
          .read(billingRepositoryProvider)
          .status(reconcile: reconcile);
      if (!mounted) return;
      if (_status?.plan != value.plan) {
        try {
          await ref.read(offlineCacheProvider).invalidateCollections([
            'agency_profile',
          ]);
        } catch (_) {
          // The server plan remains authoritative if local storage fails.
        }
        if (!mounted) return;
      }
      setState(() => _status = value);
      ref.invalidate(agencyProfileProvider);
    } catch (_) {
      if (mounted && _status == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.billingStatusError)),
        );
      }
    } finally {
      _refreshing = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkout() async {
    if (_busy || _loading) return;
    setState(() => _busy = true);
    try {
      final url = await ref
          .read(billingRepositoryProvider)
          .checkout(_period, Localizations.localeOf(context).languageCode);
      if (!mounted) return;
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw StateError('Could not launch checkout');
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.billingReturnHint)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.billingCheckoutError)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final l10n = context.l10n;
    final amount = _period == 'monthly'
        ? status?.monthlyAmount
        : status?.yearlyAmount;
    final amountLabel = amount == null
        ? '—'
        : '${NumberFormat.decimalPattern(Localizations.localeOf(context).languageCode).format(amount)} DZD';
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/agency/profile');
      },
      child: Scaffold(
        appBar: SafraPageAppBar(
          title: l10n.billingTitle,
          onBack: () => context.go('/agency/profile'),
        ),
        body: SafeArea(
          child: _loading && status == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () => _load(reconcile: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(SafraSpacing.screen),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0C6257), SafraColors.primary],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.auto_awesome,
                                  color: SafraColors.goldenYellow,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.billingTestMode,
                                    style: SafraTypography.caption.copyWith(
                                      color: const Color(0xFFFFE0A2),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              l10n.billingTitle,
                              style: SafraTypography.pageTitle.copyWith(
                                color: Colors.white,
                                fontSize: 30,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.billingSubtitle,
                              style: SafraTypography.body.copyWith(
                                color: const Color(0xFFE0F3EC),
                              ),
                            ),
                            const SizedBox(height: 22),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: .12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: .22),
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    status?.plan == 'pro'
                                        ? Icons.workspace_premium_outlined
                                        : Icons.person_outline,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.billingCurrentPlan,
                                          style: SafraTypography.caption
                                              .copyWith(
                                                color: const Color(0xFFE0F3EC),
                                              ),
                                        ),
                                        Text(
                                          status?.plan == 'pro'
                                              ? l10n.billingPro
                                              : l10n.billingSimple,
                                          style: SafraTypography.cardTitle
                                              .copyWith(color: Colors.white),
                                        ),
                                        if (status?.plan == 'pro' &&
                                            status?.expiresAt != null)
                                          Text(
                                            l10n.billingExpires(
                                              MaterialLocalizations.of(
                                                context,
                                              ).formatShortDate(
                                                status!.expiresAt!.toLocal(),
                                              ),
                                            ),
                                            style: SafraTypography.caption
                                                .copyWith(
                                                  color: const Color(
                                                    0xFFE0F3EC,
                                                  ),
                                                ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      Text(
                        l10n.billingChoosePeriod,
                        style: SafraTypography.sectionHeading,
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: 'monthly',
                            label: Text(l10n.billingMonthly),
                          ),
                          ButtonSegment(
                            value: 'yearly',
                            label: Text(l10n.billingYearly),
                          ),
                        ],
                        selected: {_period},
                        onSelectionChanged: (selection) =>
                            setState(() => _period = selection.first),
                      ),
                      const SizedBox(height: 14),
                      SafraSurfaceCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.workspace_premium_outlined,
                                  color: SafraColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.billingPro,
                                    style: SafraTypography.sectionHeading,
                                  ),
                                ),
                                Text(
                                  _period == 'monthly'
                                      ? l10n.billingMonthly
                                      : l10n.billingYearly,
                                  style: SafraTypography.caption.copyWith(
                                    color: SafraColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              amountLabel,
                              style: SafraTypography.pageTitle.copyWith(
                                color: SafraColors.primary,
                                fontSize: 29,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Divider(color: SafraColors.line),
                            const SizedBox(height: 8),
                            Text(
                              _period == 'monthly'
                                  ? l10n.billingOneMonth
                                  : l10n.billingOneYear,
                              style: SafraTypography.secondary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.billingManualRenewal,
                              style: SafraTypography.caption,
                            ),
                          ],
                        ),
                      ),
                      if (status?.checkoutStatus == 'pending') ...[
                        const SizedBox(height: 14),
                        Text(
                          l10n.billingPending,
                          style: SafraTypography.secondary,
                        ),
                      ],
                      if (amount == null || status?.configured != true) ...[
                        const SizedBox(height: 14),
                        Text(
                          l10n.billingNotReady,
                          style: SafraTypography.secondary,
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed:
                            _busy ||
                                _loading ||
                                amount == null ||
                                status?.configured != true
                            ? null
                            : _checkout,
                        icon: const Icon(Icons.open_in_new),
                        label: Text(
                          _busy
                              ? l10n.billingOpening
                              : status?.plan == 'pro'
                              ? l10n.billingExtend
                              : l10n.billingUpgrade,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.billingSecureCheckout,
                        textAlign: TextAlign.center,
                        style: SafraTypography.caption,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
