import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/safra_surface_card.dart';
import '../../../l10n/formatters.dart';
import '../../../l10n/l10n.dart';
import 'pricing_models.dart';

typedef EstimateBudget = Future<PricingEstimate> Function(Map<String, dynamic>);

/// The editable budget remains in memory for this visit only.
class PricingWorkbench extends StatefulWidget {
  const PricingWorkbench({
    super.key,
    required this.estimate,
    required this.onCreate,
    this.onEdited,
  });
  final EstimateBudget estimate;
  final Future<void> Function(String price, int capacity) onCreate;
  final VoidCallback? onEdited;

  @override
  State<PricingWorkbench> createState() => PricingWorkbenchState();
}

class PricingWorkbenchState extends State<PricingWorkbench> {
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _capacity = TextEditingController(text: '40');
  final _travelers = TextEditingController(text: '30');
  final _target = TextEditingController(text: '0');
  final _reserve = TextEditingController(text: '0');
  final _fees = TextEditingController(text: '0');
  final _selling = TextEditingController();
  final List<PricingCost> _costs = [];
  Timer? _debounce;
  PricingEstimate? _result;
  bool _ready = false, _busy = false, _failed = false, _initialized = false;
  bool _manualPrice = false;
  int _revision = 0, _rounding = 50;
  bool hasEdits = false;

  String get _language => Localizations.localeOf(context).languageCode;
  String _money(String value) => NumberFormat.currency(
    locale: numberLocale(context),
    symbol: _language == 'ar' ? 'دج' : 'DZD',
    decimalDigits: 2,
  ).format(num.parse(value));
  String _number(int n) => NumberFormat.decimalPattern(numberLocale(context)).format(n);
  String _input(String value) =>
      _language == 'fr' ? value.replaceFirst('.', ',') : value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _costs.addAll([
      PricingCost(context.l10n.pricingBus, 'fixed', '0.00', 1),
      PricingCost(context.l10n.pricingMeals, 'per_traveler', '0.00', 1),
    ]);
    _debounce = Timer(Duration.zero, _calculate);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    for (final c in [
      _capacity,
      _travelers,
      _target,
      _reserve,
      _fees,
      _selling,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() {
    if (!hasEdits) widget.onEdited?.call();
    hasEdits = true;
    _revision++;
    _debounce?.cancel();
    setState(() {
      _ready = false;
      _busy = true;
      _failed = false;
    });
    _debounce = Timer(const Duration(milliseconds: 450), _calculate);
  }

  Future<void> _calculate() async {
    final revision = ++_revision;
    final validNumbers =
        pricingCount(_capacity.text) != null &&
        pricingCount(_travelers.text, max: pricingCount(_capacity.text) ?? 1) !=
            null &&
        pricingAmount(_target.text, _language) != null &&
        pricingAmount(_reserve.text, _language, max: 50) != null &&
        pricingAmount(_fees.text, _language, max: 30) != null &&
        (!_manualPrice || pricingAmount(_selling.text, _language) != null);
    if (!(_form.currentState?.validate() ?? false) || !validNumbers) {
      setState(() {
        _ready = false;
        _busy = false;
        _failed = false;
      });
      return;
    }
    setState(() {
      _ready = false;
      _busy = true;
      _failed = false;
    });
    final payload = <String, dynamic>{
      'capacity': pricingCount(_capacity.text),
      'travelers': pricingCount(_travelers.text),
      'target_profit': pricingAmount(_target.text, _language),
      'contingency_percent': pricingAmount(_reserve.text, _language, max: 50),
      'revenue_fee_percent': pricingAmount(_fees.text, _language, max: 30),
      'rounding_dzd': _rounding,
      'costs': _costs.map((c) => c.toJson()).toList(),
      'selling_price': _manualPrice
          ? pricingAmount(_selling.text, _language)
          : null,
    };
    try {
      final result = await widget.estimate(payload);
      if (!mounted || revision != _revision) return;
      setState(() {
        _result = result;
        _ready = true;
      });
    } catch (_) {
      if (mounted && revision == _revision) setState(() => _failed = true);
    } finally {
      if (mounted && revision == _revision) setState(() => _busy = false);
    }
  }

  Future<void> _editCost([int? index]) async {
    if (index == null && _costs.length >= 30) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.pricingMaxCosts)));
      return;
    }
    final cost = await showModalBottomSheet<PricingCost>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          _CostEditor(initial: index == null ? null : _costs[index]),
    );
    if (cost == null || !mounted) return;
    if (index == null) {
      _costs.add(cost);
    } else {
      _costs[index] = cost;
    }
    _changed();
  }

  Widget _section(String title, {Widget? action}) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Row(
      children: [
        Expanded(child: Text(title, style: SafraTypography.sectionHeading)),
        ?action,
      ],
    ),
  );

  Widget _numeric(
    TextEditingController controller,
    String label, {
    int? maxCount,
    num max = 1000000000,
    String? suffix,
    Key? key,
  }) => TextFormField(
    key: key,
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: maxCount == null),
    textDirection: TextDirection.ltr,
    decoration: InputDecoration(
      labelText: label,
      suffixText: suffix,
      helperText: maxCount != null
          ? '1–${_number(maxCount)}'
          : suffix == '%'
          ? '0–${_number(max.toInt())}%'
          : null,
    ),
    onChanged: (_) => _changed(),
    autovalidateMode: AutovalidateMode.onUserInteraction,
    forceErrorText:
        controller == _travelers &&
            maxCount != null &&
            (pricingCount(controller.text) ?? 0) > maxCount
        ? '${context.l10n.pricingTravelers} ≤ ${context.l10n.pricingCapacity} (${_number(maxCount)})'
        : null,
    validator: (text) {
      if (maxCount != null) {
        final n = pricingCount(text ?? '', max: maxCount);
        return n == null ? context.l10n.pricingWholeError : null;
      }
      return pricingAmount(text ?? '', _language, max: max) == null
          ? context.l10n.pricingNumberError
          : null;
    },
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final capacity = pricingCount(_capacity.text) ?? 1;
    final travelers = (pricingCount(_travelers.text) ?? 1).clamp(1, capacity);
    final result = _result;
    return Form(
      key: _form,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              children: [
                Text(l.pricingIntro, style: SafraTypography.pageTitle),
                const SizedBox(height: 6),
                Text(l.pricingIntroHint, style: SafraTypography.secondary),
                const SizedBox(height: 20),
                _summary(result),
                if (_failed) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.pricingFailed,
                    style: const TextStyle(color: SafraColors.error),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: _calculate,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(l.pricingRetry),
                    ),
                  ),
                ] else if (!_ready && !_busy && _initialized) ...[
                  const SizedBox(height: 8),
                  Text(
                    l.pricingInvalid,
                    style: const TextStyle(color: SafraColors.error),
                  ),
                ],
                _section(l.pricingBudget),
                _BudgetCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _numeric(
                        _capacity,
                        l.pricingCapacity,
                        maxCount: 500,
                        key: const Key('pricing-capacity'),
                      ),
                      const SizedBox(height: 16),
                      _numeric(
                        _travelers,
                        l.pricingTravelers,
                        maxCount: capacity,
                        key: const Key('pricing-travelers'),
                      ),
                      Slider(
                        value: travelers.toDouble(),
                        min: 1,
                        max: capacity.toDouble(),
                        divisions: capacity > 1 ? capacity - 1 : null,
                        label: _number(travelers),
                        onChanged: capacity <= 1
                            ? null
                            : (v) {
                                _travelers.text = '${v.round()}';
                                _changed();
                              },
                      ),
                      Text(
                        l.pricingTravelersHint,
                        style: SafraTypography.caption,
                      ),
                      const SizedBox(height: 16),
                      _numeric(
                        _target,
                        l.pricingTarget,
                        suffix: _language == 'ar' ? 'دج' : 'DZD',
                        key: const Key('pricing-target'),
                      ),
                    ],
                  ),
                ),
                _section(
                  l.pricingCosts,
                  action: IconButton(
                    onPressed: () => _editCost(),
                    tooltip: l.pricingAddCost,
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: SafraColors.primary,
                    ),
                  ),
                ),
                _BudgetCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _costs.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _editCost(i),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                8,
                                10,
                                0,
                                14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _costs[i].name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => _editCost(i),
                                        tooltip: l.pricingEditCost,
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 19,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: _costs.length <= 1
                                            ? null
                                            : () {
                                                _costs.removeAt(i);
                                                _changed();
                                              },
                                        tooltip: l.pricingRemove,
                                        icon: const Icon(Icons.close, size: 19),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    _costs[i].basis == 'fixed'
                                        ? l.pricingFixed
                                        : l.pricingPerTraveler,
                                    style: SafraTypography.caption,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_money(_costs[i].unitCost)} × ${_number(_costs[i].quantity)}',
                                    style: const TextStyle(
                                      color: SafraColors.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(l.pricingBasisHint, style: SafraTypography.caption),
                const SizedBox(height: 20),
                _BudgetCard(
                  padding: EdgeInsets.zero,
                  child: ExpansionTile(
                    maintainState: true,
                    title: Text(
                      l.pricingAdvanced,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    shape: const Border(),
                    collapsedShape: const Border(),
                    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
                    children: [
                      _numeric(
                        _reserve,
                        l.pricingContingency,
                        max: 50,
                        suffix: '%',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l.pricingContingencyHint,
                        style: SafraTypography.caption,
                      ),
                      const SizedBox(height: 16),
                      _numeric(_fees, l.pricingFee, max: 30, suffix: '%'),
                      const SizedBox(height: 6),
                      Text(l.pricingFeeHint, style: SafraTypography.caption),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        initialValue: _rounding,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l.pricingRound),
                        items: [1, 10, 50, 100, 500]
                            .map(
                              (n) => DropdownMenuItem(
                                value: n,
                                child: Text(_number(n)),
                              ),
                            )
                            .toList(),
                        onChanged: (n) {
                          if (n != null) {
                            _rounding = n;
                            _changed();
                          }
                        },
                      ),
                    ],
                  ),
                ),
                _section(l.pricingWhatIf),
                _BudgetCard(
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.pricingWhatIf,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        value: _manualPrice,
                        onChanged: (v) {
                          if (v && _selling.text.isEmpty) {
                            _selling.text = _input(
                              result?.sellingPrice ?? '0.00',
                            );
                          }
                          _manualPrice = v;
                          _changed();
                        },
                      ),
                      if (_manualPrice)
                        _numeric(
                          _selling,
                          l.pricingSellingPrice,
                          key: const Key('pricing-selling'),
                        ),
                      if (!_manualPrice)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            l.pricingUseSuggested,
                            style: SafraTypography.caption,
                          ),
                        ),
                    ],
                  ),
                ),
                if (result != null) ...[
                  _section(l.pricingScenarioTitle),
                  Text(l.pricingScenarioHint, style: SafraTypography.caption),
                  const SizedBox(height: 12),
                  Opacity(
                    opacity: _ready ? 1 : .45,
                    child: Column(
                      children: [
                        for (final scenario in result.scenarios)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _BudgetCard(
                              color: scenario.travelers == travelers
                                  ? SafraColors.sage
                                  : null,
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.people_outline,
                                        size: 20,
                                        color: SafraColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${_number(scenario.travelers)} / ${_number(capacity)}',
                                          style: SafraTypography.cardTitle,
                                        ),
                                      ),
                                      Text(
                                        '${_number((scenario.travelers / capacity * 100).round())}%',
                                        style: SafraTypography.caption,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _line(
                                    l.pricingProfit,
                                    _money(scenario.profit),
                                    negative: num.parse(scenario.profit) < 0,
                                  ),
                                  const SizedBox(height: 6),
                                  _line(
                                    l.pricingNeededPrice,
                                    _money(scenario.suggestedPrice),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_ready) ...[
                    for (final warning in result.warnings.take(1))
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _BudgetCard(
                          color: SafraColors.softGold,
                          child: Text(switch (warning) {
                            'price_limit' => l.pricingPriceLimit,
                            'break_even_unreachable' =>
                              l.pricingUnreachableWarning,
                            'below_break_even' => l.pricingLossWarning,
                            _ => l.pricingTargetWarning,
                          }),
                        ),
                      ),
                  ],
                ],
                const SizedBox(height: 24),
                Text(l.pricingDisclosure, style: SafraTypography.caption),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('pricing-create'),
                  onPressed:
                      _ready &&
                          result != null &&
                          num.parse(result.sellingPrice) <= 1000000000
                      ? () => widget.onCreate(result.sellingPrice, capacity)
                      : null,
                  icon: const Icon(Icons.add, size: 20),
                  label: Text(l.pricingCreateTrip, textAlign: TextAlign.center),
                ),
                const SizedBox(height: 8),
                Text(
                  l.pricingDraftNotice,
                  style: SafraTypography.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: SafraColors.surface,
              border: Border(top: BorderSide(color: SafraColors.line)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 8, 10),
                child: Opacity(
                  opacity: _ready ? 1 : .45,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l.pricingPerTraveler,
                              style: SafraTypography.caption,
                            ),
                            Text(
                              result == null
                                  ? '—'
                                  : _money(result.sellingPrice),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: SafraColors.primary,
                                fontSize: 17,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l.pricingProfit,
                              style: SafraTypography.caption,
                            ),
                            Text(
                              result == null
                                  ? '—'
                                  : _money(result.current.profit),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color:
                                    result != null &&
                                        num.parse(result.current.profit) < 0
                                    ? SafraColors.error
                                    : SafraColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l.pricingTitle,
                        onPressed: () {
                          FocusScope.of(context).unfocus();
                          _scroll.animateTo(
                            0,
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        icon: const Icon(Icons.keyboard_arrow_up),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(String label, String value, {bool negative = false}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: Text(label, style: SafraTypography.caption)),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: negative ? SafraColors.error : null,
          ),
        ),
      ),
    ],
  );

  Widget _summary(PricingEstimate? result) {
    final l = context.l10n;
    String count(int? value) =>
        value == null || value > (pricingCount(_capacity.text) ?? 0)
        ? l.pricingNotReachable
        : _number(value);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [SafraColors.primary, Color(0xFF0D5148)],
        ),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Colors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.pricingSuggested,
                    style: const TextStyle(color: Color(0xFFDAECE7)),
                  ),
                ),
                const SizedBox(width: 10),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    color: SafraColors.goldenYellow,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      'PRO',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF173E35),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedOpacity(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              opacity: _ready ? 1 : .5,
              child: Semantics(
                liveRegion: true,
                child: Text(
                  result == null ? '—' : _money(result.suggestedPrice),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 20,
              child: _busy
                  ? Text(
                      l.pricingCalculating,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFDAECE7),
                      ),
                    )
                  : null,
            ),
            if (result != null)
              Opacity(
                opacity: _ready ? 1 : .45,
                child: Column(
                  children: [
                    const Divider(color: Color(0xFF508D80), height: 24),
                    if (_manualPrice)
                      _summaryLine(
                        l.pricingSellingPrice,
                        _money(result.sellingPrice),
                      ),
                    _summaryLine(
                      l.pricingRevenue,
                      _money(result.current.revenue),
                    ),
                    _summaryLine(
                      l.pricingTotalCost,
                      _money(result.current.totalCost),
                    ),
                    _summaryLine(
                      l.pricingProfit,
                      _money(result.current.profit),
                      bold: true,
                    ),
                    const Divider(color: Color(0xFF508D80), height: 24),
                    _summaryLine(
                      l.pricingBreakEven,
                      count(result.breakEvenTravelers),
                    ),
                    _summaryLine(
                      l.pricingTargetCount,
                      count(result.targetTravelers),
                    ),
                    const SizedBox(height: 12),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      iconColor: Colors.white,
                      collapsedIconColor: Colors.white,
                      textColor: Colors.white,
                      collapsedTextColor: Colors.white,
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: Text(
                        l.pricingCosts,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                        ),
                      ),
                      children: [
                        _summaryLine(
                          l.pricingFixedTotal,
                          _money(result.fixedCost),
                        ),
                        _summaryLine(
                          l.pricingVariableTotal,
                          _money(result.variableCost),
                        ),
                        _summaryLine(
                          l.pricingReserveTotal,
                          _money(result.current.reserve),
                        ),
                        _summaryLine(
                          l.pricingFeeTotal,
                          _money(result.current.fees),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _summaryLine(String label, String value, {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, color: Color(0xFFDAECE7)),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  fontSize: bold ? 18 : 14,
                  color: bold ? SafraColors.goldenYellow : Colors.white,
                ),
              ),
            ),
          ],
        ),
      );
}

class _CostEditor extends StatefulWidget {
  const _CostEditor({this.initial});
  final PricingCost? initial;
  @override
  State<_CostEditor> createState() => _CostEditorState();
}

class _CostEditorState extends State<_CostEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _amount, _quantity;
  late String _basis;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initial?.name);
    _amount = TextEditingController(text: widget.initial?.unitCost ?? '0');
    _quantity = TextEditingController(text: '${widget.initial?.quantity ?? 1}');
    _basis = widget.initial?.basis ?? 'fixed';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Localizations.localeOf(context).languageCode == 'fr') {
      _amount.text = _amount.text.replaceFirst('.', ',');
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final language = Localizations.localeOf(context).languageCode;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.initial == null ? l.pricingAddCost : l.pricingEditCost,
              style: SafraTypography.sectionHeading,
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              maxLength: 80,
              decoration: InputDecoration(labelText: l.pricingCostName),
              validator: (s) =>
                  s == null || s.trim().isEmpty ? l.pricingNameError : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _basis,
              isExpanded: true,
              items: [
                DropdownMenuItem(value: 'fixed', child: Text(l.pricingFixed)),
                DropdownMenuItem(
                  value: 'per_traveler',
                  child: Text(l.pricingPerTraveler),
                ),
              ],
              onChanged: (v) => setState(() => _basis = v ?? 'fixed'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              textDirection: TextDirection.ltr,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l.pricingUnitCost),
              validator: (s) => pricingAmount(s ?? '', language) == null
                  ? l.pricingNumberError
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _quantity,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.pricingQuantity),
              validator: (s) => pricingCount(s ?? '', max: 1000) == null
                  ? l.pricingWholeError
                  : null,
            ),
            const SizedBox(height: 6),
            Text(l.pricingRange, style: SafraTypography.caption),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                Navigator.of(context).pop(
                  PricingCost(
                    _name.text.trim(),
                    _basis,
                    pricingAmount(_amount.text, language)!,
                    pricingCount(_quantity.text, max: 1000)!,
                  ),
                );
              },
              child: Text(l.pricingSaveCost),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.pricingCancel),
            ),
          ],
        ),
      ),
    );
  }
}

// Material sits inside the decorated surface so ink from switches and tiles is visible.
class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(14),
  });
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    color: color,
    padding: padding,
    child: Material(type: MaterialType.transparency, child: child),
  );
}
