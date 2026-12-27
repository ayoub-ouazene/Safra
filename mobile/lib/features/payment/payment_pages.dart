import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../l10n/formatters.dart';
import '../../l10n/localized_text.dart';

abstract final class PaymentRoutes {
  static const method = '/traveler/payment/method';
  static const awaiting = '/traveler/payment/awaiting';
  static const processing = '/traveler/payment/processing';
  static const success = '/traveler/payment/success';
  static const failure = '/traveler/payment/failure';
  static const expired = '/traveler/payment/expired';
  static const agencyOverview = '/agency/payment/overview';
  static const agencyConnection = '/agency/payment/chargily';

  static String location(String path, PaymentFlowData data) =>
      Uri(path: path, queryParameters: data.toQueryParameters()).toString();

  static String reservationLocation(PaymentFlowData data) =>
      data.reservationId.isEmpty
      ? '/traveler?tab=1'
      : '/traveler/reservations/${Uri.encodeComponent(data.reservationId)}';
}

class PaymentFlowData {
  const PaymentFlowData({
    this.reservationId = '',
    this.tripId = '',
    this.tripTitle = 'Timimoun Red Oasis Trek',
    this.reference = '#SAF-2026-0412',
    this.totalDzd = 37000,
    this.seats = 2,
    this.method = 'online',
  });

  final String reservationId;
  final String tripId;
  final String tripTitle;
  final String reference;
  final double totalDzd;
  final int seats;
  final String method;

  PaymentFlowData copyWith({String? method}) => PaymentFlowData(
    reservationId: reservationId,
    tripId: tripId,
    tripTitle: tripTitle,
    reference: reference,
    totalDzd: totalDzd,
    seats: seats,
    method: method ?? this.method,
  );

  Map<String, String> toQueryParameters() => {
    if (reservationId.isNotEmpty) 'reservation_id': reservationId,
    if (tripId.isNotEmpty) 'trip_id': tripId,
    'trip_title': tripTitle,
    'reference': reference,
    'amount': totalDzd.toString(),
    'seats': seats.toString(),
    'method': method,
  };

  factory PaymentFlowData.fromUri(Uri uri) {
    final params = uri.queryParameters;
    return PaymentFlowData(
      reservationId: params['reservation_id'] ?? '',
      tripId: params['trip_id'] ?? '',
      tripTitle: params['trip_title'] ?? 'Timimoun Red Oasis Trek',
      reference: params['reference'] ?? '#SAF-2026-0412',
      totalDzd: double.tryParse(params['amount'] ?? '') ?? 37000,
      seats: int.tryParse(params['seats'] ?? '') ?? 2,
      method: params['method'] ?? 'online',
    );
  }

  String amountLabel(BuildContext context) =>
      localizedDzd(context, localizedNumber(context, totalDzd));
}

class PaymentMethodPage extends StatefulWidget {
  const PaymentMethodPage({required this.data, super.key});

  final PaymentFlowData data;

  @override
  State<PaymentMethodPage> createState() => _PaymentMethodPageState();
}

class _PaymentMethodPageState extends State<PaymentMethodPage> {
  late String _method = widget.data.method;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return _PaymentScaffold(
      title: 'P1 · Payment method and conditions',
      children: [
        const _PaymentHeading(title: 'Choose how to pay', subtitle: null),
        const SizedBox(height: SafraSpacing.md),
        LocalizedText(data.tripTitle, style: SafraTypography.cardTitle),
        const SizedBox(height: SafraSpacing.md),
        _PaymentLine(
          label: 'Total for ${data.seats} travelers',
          value: data.amountLabel(context),
        ),
        const SizedBox(height: SafraSpacing.lg),
        const LocalizedText(
          'Available for this trip',
          style: SafraTypography.sectionHeading,
        ),
        const SizedBox(height: SafraSpacing.sm),
        for (final (method, title, description) in const [
          ('cash', 'Cash at agency', 'Full amount'),
          ('online', 'Online checkout', 'Full amount'),
          ('deposit', 'Deposit online, rest in cash', 'If offered'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: SafraSpacing.md),
            child: _SelectablePaymentMethod(
              title: title,
              description: description,
              selected: _method == method,
              onTap: () => setState(() => _method = method),
            ),
          ),
        const _PaymentNotice(
          'Payment screens are a preview. Safra does not process a payment here.',
        ),
        const SizedBox(height: SafraSpacing.md),
        FilledButton(
          onPressed: () => context.push(
            PaymentRoutes.location(
              PaymentRoutes.awaiting,
              data.copyWith(method: _method),
            ),
          ),
          child: const LocalizedText('Continue to payment conditions'),
        ),
      ],
    );
  }
}

class PaymentAwaitingPage extends StatelessWidget {
  const PaymentAwaitingPage({required this.data, super.key});

  final PaymentFlowData data;

  @override
  Widget build(BuildContext context) => _PaymentScaffold(
    title: 'P2 · Awaiting payment',
    children: [
      const _PaymentHeading(
        title: 'Your place is on hold',
        subtitle: 'Provisionally accepted by the agency.',
      ),
      const SizedBox(height: SafraSpacing.md),
      _PaymentLine(
        label: 'Amount due online',
        value: data.amountLabel(context),
      ),
      const SizedBox(height: SafraSpacing.md),
      const _PaymentLine(
        label: 'Payment deadline',
        value: 'Shown in reservation',
      ),
      const SizedBox(height: SafraSpacing.md),
      const _PaymentNotice(
        'Complete payment before the displayed deadline. This preview will not charge you.',
      ),
      const SizedBox(height: SafraSpacing.md),
      FilledButton(
        onPressed: data.method == 'cash'
            ? null
            : () => context.push(
                PaymentRoutes.location(PaymentRoutes.processing, data),
              ),
        child: const LocalizedText('Pay now'),
      ),
      const SizedBox(height: SafraSpacing.md),
      OutlinedButton(
        onPressed: () => context.go(PaymentRoutes.reservationLocation(data)),
        child: const LocalizedText('View reservation'),
      ),
    ],
  );
}

class PaymentProcessingPage extends StatelessWidget {
  const PaymentProcessingPage({required this.data, super.key});

  final PaymentFlowData data;

  @override
  Widget build(BuildContext context) => _PaymentScaffold(
    title: 'P3 · Payment processing',
    children: [
      const _PaymentHeading(
        title: 'Opening secure checkout',
        subtitle: 'You would continue in a hosted payment page.',
      ),
      const SizedBox(height: SafraSpacing.md),
      const _PaymentNotice(
        'This prototype does not open a checkout or collect card details.',
      ),
      const SizedBox(height: SafraSpacing.md),
      _PaymentLine(label: 'Reservation', value: 'Awaiting confirmation'),
      const SizedBox(height: SafraSpacing.md),
      OutlinedButton(
        onPressed: () => context.go(PaymentRoutes.reservationLocation(data)),
        child: const LocalizedText('Return to reservation'),
      ),
    ],
  );
}

class PaymentSuccessPage extends StatelessWidget {
  const PaymentSuccessPage({required this.data, super.key});

  final PaymentFlowData data;

  @override
  Widget build(BuildContext context) => _PaymentScaffold(
    title: 'P4 · Payment success',
    children: [
      const _PaymentHeading(
        title: 'Payment confirmed',
        subtitle: 'Your reservation is confirmed.',
        color: SafraColors.primary,
      ),
      const SizedBox(height: SafraSpacing.md),
      _PaymentLine(label: 'Amount paid', value: data.amountLabel(context)),
      const SizedBox(height: SafraSpacing.md),
      const _PaymentLine(
        label: 'Cash balance, if any',
        value: 'Shown by agency',
      ),
      const SizedBox(height: SafraSpacing.md),
      const _PaymentNotice(
        'Keep the receipt and review your departure details in the reservation.',
      ),
      const SizedBox(height: SafraSpacing.md),
      FilledButton(
        onPressed: () => context.go(PaymentRoutes.reservationLocation(data)),
        child: const LocalizedText('View reservation details'),
      ),
    ],
  );
}

class PaymentFailurePage extends StatelessWidget {
  const PaymentFailurePage({required this.data, super.key});

  final PaymentFlowData data;

  @override
  Widget build(BuildContext context) => _PaymentScaffold(
    title: 'P5 · Payment failure',
    children: [
      const _PaymentHeading(
        title: 'Payment not completed',
        subtitle: 'Your reservation is not confirmed yet.',
        color: SafraColors.error,
      ),
      const SizedBox(height: SafraSpacing.md),
      const _PaymentNotice(
        'No successful payment was reported. Check the reservation before retrying.',
      ),
      const SizedBox(height: SafraSpacing.md),
      FilledButton(
        onPressed: () => context.push(
          PaymentRoutes.location(PaymentRoutes.processing, data),
        ),
        child: const LocalizedText('Check status and retry'),
      ),
      const SizedBox(height: SafraSpacing.md),
      OutlinedButton(
        onPressed: () => context.go(PaymentRoutes.reservationLocation(data)),
        child: const LocalizedText('Back to reservation'),
      ),
    ],
  );
}

class PaymentExpiredPage extends StatelessWidget {
  const PaymentExpiredPage({required this.data, super.key});

  final PaymentFlowData data;

  @override
  Widget build(BuildContext context) => _PaymentScaffold(
    title: 'P6 · Payment expired',
    children: [
      const _PaymentHeading(
        title: 'Payment window ended',
        subtitle: 'The provisional place is no longer held.',
      ),
      const SizedBox(height: SafraSpacing.md),
      const _PaymentNotice(
        'Return to the trip to see whether places are available, or review other reservations.',
      ),
      const SizedBox(height: SafraSpacing.md),
      FilledButton(
        onPressed: data.tripId.isEmpty
            ? () => context.go('/traveler')
            : () => context.go(
                Uri(
                  path: '/traveler/trip-details',
                  queryParameters: {'trip_id': data.tripId},
                ).toString(),
              ),
        child: const LocalizedText('View trip'),
      ),
      const SizedBox(height: SafraSpacing.md),
      OutlinedButton(
        onPressed: () => context.go('/traveler?tab=1'),
        child: const LocalizedText('My reservations'),
      ),
    ],
  );
}

class AgencyPaymentSettingsPage extends StatefulWidget {
  const AgencyPaymentSettingsPage({required this.tripId, super.key});

  final String tripId;

  @override
  State<AgencyPaymentSettingsPage> createState() =>
      _AgencyPaymentSettingsPageState();
}

class _AgencyPaymentSettingsPageState extends State<AgencyPaymentSettingsPage> {
  final _depositController = TextEditingController();
  final _deadlineController = TextEditingController();
  bool _cashEnabled = true;
  bool _onlineEnabled = false;
  bool _depositEnabled = false;
  bool _connected = false;

  @override
  void dispose() {
    _depositController.dispose();
    _deadlineController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final connected = await context.push<bool>(PaymentRoutes.agencyConnection);
    if (mounted && connected == true) {
      setState(() => _connected = true);
    }
  }

  void _save() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment settings saved for this preview.')),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const SafraPageAppBar(title: 'P7 · Agency payment settings'),
    body: ListView(
      padding: const EdgeInsets.all(SafraSpacing.screen),
      children: [
        const _PaymentHeading(
          title: 'Payment options',
          subtitle: 'Set methods for this trip only.',
        ),
        _AgencyOptionTile(
          title: 'Cash at agency',
          status: _cashEnabled ? 'Enabled' : 'Disabled',
          value: _cashEnabled,
          onChanged: (value) => setState(() => _cashEnabled = value),
        ),
        const SizedBox(height: SafraSpacing.md),
        _AgencyOptionTile(
          title: 'Online payment',
          status: _connected ? 'Available' : 'Available when connected',
          value: _onlineEnabled,
          onChanged: _connected
              ? (value) => setState(() => _onlineEnabled = value)
              : null,
        ),
        const SizedBox(height: SafraSpacing.md),
        _AgencyOptionTile(
          title: 'Hybrid deposit',
          status: 'Optional',
          value: _depositEnabled,
          onChanged: (value) => setState(() => _depositEnabled = value),
        ),
        const SizedBox(height: SafraSpacing.md),
        _PaymentTextField(
          label: 'Deposit amount',
          hint: 'Enter DZD amount',
          controller: _depositController,
          keyboardType: TextInputType.number,
          enabled: _depositEnabled,
        ),
        const SizedBox(height: SafraSpacing.md),
        _PaymentTextField(
          label: 'Payment deadline',
          hint: 'Set duration after approval',
          controller: _deadlineController,
        ),
        const SizedBox(height: SafraSpacing.md),
        const _PaymentNotice(
          'Publish payment conditions clearly before travelers submit a request.',
        ),
        const SizedBox(height: SafraSpacing.md),
        if (!_connected) ...[
          OutlinedButton(
            onPressed: _connect,
            child: const LocalizedText('Connect Chargily account'),
          ),
          const SizedBox(height: SafraSpacing.sm),
        ],
        FilledButton(
          onPressed: _save,
          child: const LocalizedText('Save payment settings'),
        ),
      ],
    ),
  );
}

class AgencyPaymentConnectionPage extends StatefulWidget {
  const AgencyPaymentConnectionPage({super.key});

  @override
  State<AgencyPaymentConnectionPage> createState() =>
      _AgencyPaymentConnectionPageState();
}

class _AgencyPaymentConnectionPageState
    extends State<AgencyPaymentConnectionPage> {
  final _merchantController = TextEditingController();
  final _secretController = TextEditingController();
  bool _connecting = false;
  String? _error;

  @override
  void dispose() {
    _merchantController.dispose();
    _secretController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_merchantController.text.trim().isEmpty ||
        _secretController.text.trim().isEmpty) {
      setState(() => _error = 'Enter both credentials to preview this screen.');
      return;
    }
    setState(() {
      _connecting = true;
      _error = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const SafraPageAppBar(title: 'P8 · Connect Chargily account'),
    body: ListView(
      padding: const EdgeInsets.all(SafraSpacing.screen),
      children: [
        const _PaymentHeading(
          title: 'Connect merchant account',
          subtitle: 'Online collections go to your agency account.',
        ),
        const _PaymentLine(label: 'Connection status', value: 'Not connected'),
        const SizedBox(height: SafraSpacing.lg),
        _PaymentTextField(
          label: 'Merchant identifier',
          hint: 'Enter agency identifier',
          controller: _merchantController,
        ),
        const SizedBox(height: SafraSpacing.md),
        _PaymentTextField(
          label: 'Secret credential',
          hint: 'Enter secret credential',
          controller: _secretController,
          obscureText: true,
        ),
        const SizedBox(height: SafraSpacing.md),
        const _PaymentNotice(
          'Credentials are not sent or saved. This is a screen preview only.',
        ),
        if (_error != null) ...[
          const SizedBox(height: SafraSpacing.sm),
          LocalizedText(
            _error!,
            style: const TextStyle(color: SafraColors.error),
          ),
        ],
        const SizedBox(height: SafraSpacing.md),
        FilledButton(
          onPressed: _connecting ? null : _connect,
          child: _connecting
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const LocalizedText('Connect account'),
        ),
        const SizedBox(height: SafraSpacing.md),
        OutlinedButton(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No merchant connection has been attempted.'),
            ),
          ),
          child: const LocalizedText('Troubleshoot connection'),
        ),
      ],
    ),
  );
}

class AgencyPaymentOverviewPage extends StatefulWidget {
  const AgencyPaymentOverviewPage({super.key});

  @override
  State<AgencyPaymentOverviewPage> createState() =>
      _AgencyPaymentOverviewPageState();
}

class _AgencyPaymentOverviewPageState extends State<AgencyPaymentOverviewPage> {
  String _tripFilter = 'Timimoun Red Oasis';
  String _statusFilter = 'All statuses';

  static const _records = [
    ('Amina Benali', 'Online confirmed'),
    ('Karim Saidi', 'Awaiting payment'),
    ('Nadia Bouzid', 'Cash due to agency'),
  ];

  @override
  Widget build(BuildContext context) {
    final records = _records
        .where(
          (record) =>
              _statusFilter == 'All statuses' || record.$2 == _statusFilter,
        )
        .toList(growable: false);
    return Scaffold(
      appBar: const SafraPageAppBar(title: 'P9 · Agency payment overview'),
      body: ListView(
        padding: const EdgeInsets.all(SafraSpacing.screen),
        children: [
          const _PaymentHeading(
            title: 'Payment overview',
            subtitle: 'Filter by trip or payment status.',
          ),
          _FilterRow(
            label: 'Trip',
            value: _tripFilter,
            options: const ['Timimoun Red Oasis', 'All trips'],
            onChanged: (value) => setState(() => _tripFilter = value),
          ),
          const SizedBox(height: SafraSpacing.md),
          _FilterRow(
            label: 'Filter',
            value: _statusFilter,
            options: const [
              'All statuses',
              'Online confirmed',
              'Awaiting payment',
              'Cash due to agency',
            ],
            onChanged: (value) => setState(() => _statusFilter = value),
          ),
          const SizedBox(height: SafraSpacing.lg),
          const LocalizedText(
            'Reservations',
            style: SafraTypography.sectionHeading,
          ),
          const SizedBox(height: SafraSpacing.sm),
          for (final record in records) ...[
            _PaymentLine(label: record.$1, value: record.$2),
            const SizedBox(height: SafraSpacing.md),
          ],
          if (records.isEmpty)
            const _PaymentNotice('No reservations match this filter.'),
          const _PaymentNotice(
            'Example payment statuses for this screen preview; no live payment data is loaded.',
          ),
        ],
      ),
    );
  }
}

class _PaymentScaffold extends StatelessWidget {
  const _PaymentScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: SafraPageAppBar(title: title),
    body: ListView(
      padding: const EdgeInsets.all(SafraSpacing.screen),
      children: children,
    ),
  );
}

class _PaymentHeading extends StatelessWidget {
  const _PaymentHeading({
    required this.title,
    required this.subtitle,
    this.color,
  });

  final String title;
  final String? subtitle;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LocalizedText(
        title,
        style: SafraTypography.pageTitle.copyWith(color: color),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: SafraSpacing.sm),
        LocalizedText(subtitle!, style: SafraTypography.secondary),
      ],
    ],
  );
}

class _PaymentLine extends StatelessWidget {
  const _PaymentLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Row(
      children: [
        Expanded(child: LocalizedText(label, maxLines: 2)),
        const SizedBox(width: SafraSpacing.sm),
        Flexible(
          child: LocalizedText(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            style: SafraTypography.body.copyWith(
              color: SafraColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PaymentNotice extends StatelessWidget {
  const _PaymentNotice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    color: SafraColors.surface,
    padding: const EdgeInsets.all(12),
    child: LocalizedText(text, style: SafraTypography.secondary),
  );
}

class _SelectablePaymentMethod extends StatelessWidget {
  const _SelectablePaymentMethod({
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
  Widget build(BuildContext context) => SafraSurfaceCard(
    onTap: onTap,
    color: selected ? SafraColors.sage : null,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: Row(
      children: [
        Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          color: selected ? SafraColors.primary : SafraColors.muted,
        ),
        const SizedBox(width: SafraSpacing.sm),
        Expanded(child: LocalizedText(title)),
        const SizedBox(width: SafraSpacing.sm),
        LocalizedText(
          description,
          style: SafraTypography.secondary.copyWith(
            color: SafraColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _AgencyOptionTile extends StatelessWidget {
  const _AgencyOptionTile({
    required this.title,
    required this.status,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String status;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LocalizedText(title),
              const SizedBox(height: SafraSpacing.xs),
              LocalizedText(
                status,
                style: SafraTypography.caption.copyWith(
                  color: SafraColors.primary,
                ),
              ),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    ),
  );
}

class _PaymentTextField extends StatelessWidget {
  const _PaymentTextField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.enabled = true,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LocalizedText(label, style: SafraTypography.caption),
      const SizedBox(height: SafraSpacing.xs),
      TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        enabled: enabled,
        decoration: InputDecoration(hintText: hint),
      ),
    ],
  );
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    child: Row(
      children: [
        LocalizedText(label),
        const SizedBox(width: SafraSpacing.sm),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              alignment: AlignmentDirectional.centerEnd,
              items: [
                for (final option in options)
                  DropdownMenuItem(
                    value: option,
                    alignment: AlignmentDirectional.centerEnd,
                    child: LocalizedText(
                      option,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (next) {
                if (next != null) onChanged(next);
              },
            ),
          ),
        ),
      ],
    ),
  );
}
