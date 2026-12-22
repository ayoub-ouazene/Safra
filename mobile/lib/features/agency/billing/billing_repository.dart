import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/api_providers.dart';

final billingRepositoryProvider = Provider<BillingRepository>(
  (ref) => BillingRepository(ref.watch(dioProvider)),
);

class BillingStatus {
  const BillingStatus({
    required this.plan,
    required this.configured,
    this.expiresAt,
    this.monthlyAmount,
    this.yearlyAmount,
    this.checkoutStatus,
  });

  factory BillingStatus.fromJson(Map<String, dynamic> json) => BillingStatus(
    plan: json['plan'] as String? ?? 'simple',
    configured: json['configured'] as bool? ?? false,
    expiresAt: DateTime.tryParse(json['expires_at'] as String? ?? ''),
    monthlyAmount: json['monthly_amount_dzd'] as int?,
    yearlyAmount: json['yearly_amount_dzd'] as int?,
    checkoutStatus: json['checkout_status'] as String?,
  );

  final String plan;
  final bool configured;
  final DateTime? expiresAt;
  final int? monthlyAmount;
  final int? yearlyAmount;
  final String? checkoutStatus;
}

class BillingRepository {
  const BillingRepository(this._dio);
  final Dio _dio;

  Future<BillingStatus> status({bool reconcile = false}) async {
    final response = reconcile
        ? await _dio.post<Map<String, dynamic>>('/agency/billing/reconcile')
        : await _dio.get<Map<String, dynamic>>('/agency/billing/status');
    return BillingStatus.fromJson(response.data!);
  }

  Future<Uri> checkout(String period, String locale) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/agency/billing/checkouts',
      data: {'period': period, 'locale': locale},
    );
    final raw = response.data?['checkout_url'];
    if (raw is! String) throw const FormatException('Missing checkout URL');
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        uri.scheme != 'https' ||
        !{'pay.chargily.dz', 'pay.chargily.net'}.contains(uri.host)) {
      throw const FormatException('Unexpected checkout URL');
    }
    return uri;
  }
}
