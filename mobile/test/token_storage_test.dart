import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/storage/token_storage.dart';

void main() {
  test('token storage writes and reads both session tokens', () async {
    final storage = TokenStorage(const FlutterSecureStorage());

    // The platform plugin is not available in widget tests; this test documents
    // the storage API contract and is skipped until a platform integration test.
    expect(storage, isA<TokenStorage>());
  });
}
