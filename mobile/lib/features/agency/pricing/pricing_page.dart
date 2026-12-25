import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/safra_page_header.dart';
import '../../../l10n/l10n.dart';
import '../../../providers/offline_cache_providers.dart';
import '../agency_provider.dart';
import 'pricing_models.dart';
import 'pricing_repository.dart';
import 'pricing_workbench.dart';

class AgencyPricingPage extends ConsumerStatefulWidget {
  const AgencyPricingPage({super.key});
  @override
  ConsumerState<AgencyPricingPage> createState() => _AgencyPricingPageState();
}

class _AgencyPricingPageState extends ConsumerState<AgencyPricingPage>
    with WidgetsBindingObserver {
  final _workbench = GlobalKey<PricingWorkbenchState>();
  ProPricingAccess? _access;
  Timer? _expiry;
  bool _checking = true, _failed = false, _denied = false;
  bool _leaving = false;
  bool _edited = false;
  int _generation = 0;
  String? _userId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _userId = ref.read(offlineAccountProvider)?.userId;
    _check();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  void _deny() {
    _expiry?.cancel();
    _access = null;
    _denied = true;
    ref.invalidate(agencyProfileProvider);
    ref.invalidate(pricingAccessProvider);
  }

  Future<void> _check() async {
    final generation = ++_generation;
    setState(() {
      _checking = true;
      _failed = false;
    });
    try {
      final access = await ref.read(pricingRepositoryProvider).access();
      if (!mounted || generation != _generation) return;
      _expiry?.cancel();
      if (!access.isActive) {
        _deny();
        return;
      }
      _access = access;
      _denied = false;
      final deadline = access.deadline;
      if (deadline != null) {
        _expiry = Timer(deadline.difference(DateTime.now()), () {
          if (mounted) setState(_deny);
        });
      }
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      if (e.statusCode == 403 ||
          e.statusCode == 401 ||
          e.code == 'AGENCY_NOT_FOUND') {
        _deny();
      } else {
        _failed = true;
      }
    } catch (_) {
      if (mounted && generation == _generation) _failed = true;
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _checking = false);
      }
    }
  }

  Future<PricingEstimate> _estimate(Map<String, dynamic> data) async {
    try {
      return await ref.read(pricingRepositoryProvider).estimate(data);
    } on ApiException catch (e) {
      if (mounted &&
          ([401, 403].contains(e.statusCode) || e.code == 'AGENCY_NOT_FOUND')) {
        setState(_deny);
      }
      rethrow;
    }
  }

  Future<void> _back() async {
    if (_leaving) return;
    _leaving = true;
    try {
      if (_workbench.currentState?.hasEdits ?? false) {
        final l = context.l10n;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l.pricingDiscardTitle),
            content: Text(l.pricingDiscardBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.pricingStay),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l.pricingLeave),
              ),
            ],
          ),
        );
        if (leave != true || !mounted) return;
      }
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/agency');
      }
    } finally {
      _leaving = false;
    }
  }

  Future<void> _create(String price, int capacity) async {
    // Refresh entitlement before handing the estimate to a new, editable draft.
    await _check();
    if (!mounted ||
        _denied ||
        _failed ||
        _access == null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    await context.push(
      '/agency/trips/new',
      extra: PricingDraftSeed(price, capacity),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(offlineAccountProvider);
    final sameAccount = account?.role == 'agency' && account?.userId == _userId;
    final l = context.l10n;
    final permitted = sameAccount && !_denied && _access != null;
    return PopScope(
      canPop: !_edited && ModalRoute.of(context)?.isFirst != true,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: SafraPageAppBar(title: l.pricingTitle, onBack: _back),
        body: permitted
            ? Column(
                children: [
                  if (_failed)
                    MaterialBanner(
                      content: Text(l.pricingAccessFailed),
                      actions: [
                        TextButton(
                          onPressed: _check,
                          child: Text(l.pricingRetry),
                        ),
                      ],
                    ),
                  Expanded(
                    child: IgnorePointer(
                      ignoring: _checking || _failed,
                      child: PricingWorkbench(
                        key: _workbench,
                        estimate: _estimate,
                        onCreate: _create,
                        onEdited: () => setState(() => _edited = true),
                      ),
                    ),
                  ),
                ],
              )
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _checking
                            ? l.pricingChecking
                            : _denied || !sameAccount
                            ? l.pricingProOnly
                            : l.pricingAccessFailed,
                        textAlign: TextAlign.center,
                      ),
                      if (!_checking && !_denied && sameAccount)
                        TextButton(
                          onPressed: _check,
                          child: Text(l.pricingRetry),
                        ),
                      if (!_checking)
                        TextButton(
                          onPressed: _back,
                          child: Text(l.pricingBack),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
