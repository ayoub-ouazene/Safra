import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/core/network/api_config.dart';
import 'package:mobile/core/security/offline_session_store.dart';
import 'package:mobile/core/security/token_storage.dart';
import 'package:mobile/data/models/auth_models.dart';
import 'package:mobile/features/auth/password_recovery_navigation.dart';
import 'package:mobile/providers/api_providers.dart';

void main() {
  if (!kDebugMode || ApiConfig.baseUrl != 'http://127.0.0.1:8004/api/v1') {
    throw StateError(
      'Use a debug build with the SAFRA-23 loopback mock backend.',
    );
  }
  runApp(
    ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWith((_) => _MemoryTokens()),
        apiClientProvider.overrideWith((ref) {
          final client = ApiClient(
            tokenStorage: ref.watch(tokenStorageProvider),
          );
          ref.onDispose(client.close);
          return client;
        }),
        sessionGateProvider.overrideWith((ref) {
          final gate = SessionGate(
            ref.watch(apiClientProvider),
            ref.watch(authRepositoryProvider),
            tokenStorage: ref.watch(tokenStorageProvider),
            offlineStore: _MemoryIdentity(),
          );
          ref.onDispose(gate.dispose);
          return gate;
        }),
      ],
      child: const _ManualRecoveryLauncher(),
    ),
  );
}

class _ManualRecoveryLauncher extends ConsumerStatefulWidget {
  const _ManualRecoveryLauncher();

  @override
  ConsumerState<_ManualRecoveryLauncher> createState() =>
      _ManualRecoveryLauncherState();
}

class _ManualRecoveryLauncherState
    extends ConsumerState<_ManualRecoveryLauncher> {
  final _token = TextEditingController();
  bool _opened = false;
  bool _invalid = false;

  void _open() {
    final entry = PasswordResetEntry.fromToken(_token.text.trim());
    if (entry == null) {
      setState(() => _invalid = true);
      return;
    }
    _token.clear();
    setState(() => _opened = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(entry.open(ref.read(appRouterProvider)));
    });
  }

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_opened) return const SafraApp();
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('SAFRA-23 local recovery test')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text('Enter the token from the isolated mock inbox.'),
              const SizedBox(height: 12),
              TextField(
                controller: _token,
                obscureText: true,
                autofillHints: null,
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                onChanged: (_) {
                  if (_invalid) setState(() => _invalid = false);
                },
                onSubmitted: (_) => _open(),
                decoration: InputDecoration(
                  labelText: 'Mock inbox token',
                  errorText: _invalid ? 'Enter the 43-character token.' : null,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _open,
                child: const Text('Open reset screen'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemoryTokens extends TokenStorage {
  String? _access;
  String? _refresh;
  String? _pendingRegistration;

  @override
  Future<String?> readAccessToken() async => _access;

  @override
  Future<String?> readRefreshToken() async => _refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }

  @override
  Future<String?> readPendingRegistration() async => _pendingRegistration;

  @override
  Future<void> savePendingRegistration(String value) async =>
      _pendingRegistration = value;

  @override
  Future<void> clearPendingRegistration() async => _pendingRegistration = null;
}

class _MemoryIdentity extends OfflineSessionStore {
  SessionInfo? _session;

  @override
  Future<void> save(SessionInfo session) async => _session = session;

  @override
  Future<SessionInfo?> readForAccessToken(String? accessToken) async =>
      accessToken == null ? null : _session;

  @override
  Future<void> clear() async => _session = null;
}
