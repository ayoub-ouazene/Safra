import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../providers/offline_cache_providers.dart';
import '../agency_provider.dart' show agencyProfileProvider;
import 'pricing_models.dart';

class ProPricingAccess {
  ProPricingAccess.fromJson(Map<String, dynamic> json) {
    final expiry = DateTime.tryParse(json['expires_at'] as String? ?? '');
    final serverNow = DateTime.parse(json['server_now'] as String);
    // Use the server's remaining interval rather than trusting the phone clock.
    if (expiry != null) {
      deadline = DateTime.now().add(expiry.difference(serverNow));
    }
  }
  DateTime? deadline;
  bool get isActive => deadline == null || deadline!.isAfter(DateTime.now());
}

class PricingRepository {
  PricingRepository(this._api);
  final ApiClient _api;

  Future<ProPricingAccess> access() async => ProPricingAccess.fromJson(
    Map<String, dynamic>.from(
      (await _api.get('/agency/pricing/access')).data as Map,
    ),
  );

  Future<PricingEstimate> estimate(Map<String, dynamic> payload) async =>
      PricingEstimate.fromJson(
        Map<String, dynamic>.from(
          (await _api.post('/agency/pricing/estimate', data: payload)).data
              as Map,
        ),
      );
}

final pricingRepositoryProvider = Provider(
  (ref) => PricingRepository(ref.watch(apiClientProvider)),
);

final pricingAccessProvider = FutureProvider.autoDispose<ProPricingAccess>((
  ref,
) {
  final account = ref.watch(offlineAccountProvider);
  ref.watch(
    agencyProfileProvider.select(
      (value) =>
          (value.valueOrNull?.planTier, value.valueOrNull?.planExpiresAt),
    ),
  );
  if (account?.role != 'agency') throw StateError('Agency session required');
  return ref.watch(pricingRepositoryProvider).access();
});
