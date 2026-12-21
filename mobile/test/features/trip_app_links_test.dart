import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/trip_details/trip_app_links.dart';
import 'package:mobile/features/trip_details/trip_sharing.dart';

void main() {
  const id = 'fcf2b4de-4675-4dea-aaf8-506029c8bd13';

  test('shared trip URL round trips through the Android link parser', () {
    expect(tripShareUrl(id).toString(), 'https://$tripShareHost/trips/$id');
    expect(
      parseTripAppLink(tripShareUrl(id).toString(), trustedHost: tripShareHost),
      id,
    );
  });

  test('rejects a different origin and non-trip links', () {
    for (final link in [
      'http://$tripShareHost/trips/$id',
      'https://evil.example/trips/$id',
      'https://$tripShareHost.evil.example/trips/$id',
      'https://$tripShareHost:444/trips/$id',
      'https://$tripShareHost/trips/$id?redirect=1',
      'https://$tripShareHost/trips/$id#fragment',
      'https://$tripShareHost/trips/not-a-uuid',
      'https://$tripShareHost/reset-password',
    ]) {
      expect(
        parseTripAppLink(link, trustedHost: tripShareHost),
        isNull,
        reason: link,
      );
    }
  });
}
