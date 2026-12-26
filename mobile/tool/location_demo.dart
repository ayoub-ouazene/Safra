// Explicit debug entry point. The production app never imports this file.
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/features/trip_location/location_sharing.dart';
import 'package:mobile/features/trip_location/traveler_map.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/l10n/l10n.dart';
import 'package:mobile/providers/api_providers.dart';

const _host = 'http://127.0.0.1:8006';

void main() {
  if (!kDebugMode) throw UnsupportedError('Debug only');
  runApp(
    MaterialApp(
      theme: buildSafraTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const _Demo(),
    ),
  );
}

class _Demo extends StatefulWidget {
  const _Demo();
  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> {
  final _pin = TextEditingController();
  bool _consent = false;
  bool _busy = false;
  String? _error;
  String? _booking;
  String? _trip;
  Dio? _agency;
  Dio? _traveler;

  Dio _client(String token) => Dio(
    BaseOptions(
      baseUrl: '$_host/api/v1',
      headers: {'Authorization': 'Bearer $token'},
      followRedirects: false,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  Future<void> _pair() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final client = Dio(BaseOptions(connectTimeout: const Duration(seconds: 5)));
    try {
      final response = await client.post<Map<String, dynamic>>(
        '$_host/pair?consent=true',
        options: Options(
          followRedirects: false,
          headers: {'X-Demo-Pin': _pin.text.trim()},
        ),
      );
      if (!mounted) return;
      final data = response.data!;
      _booking = data['booking'] as String;
      _trip = data['trip'] as String;
      _agency = _client(data['agency'] as String);
      _traveler = _client(data['traveler'] as String);
      _pin.clear();
    } on DioException catch (e) {
      _error = e.response?.statusCode == 403
          ? 'Check the pairing code.'
          : 'Check the USB cable and port 8006.';
    } finally {
      client.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _pin.dispose();
    _agency?.close();
    _traveler?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: const Text('Safra · GPS test')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'One phone, two roles',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            const Text(
              'Simulated check-in · Pro agency · Local data only. Your real GPS position goes to the computer over USB when you start sharing.',
            ),
            const SizedBox(height: 18),
            if (_traveler == null) ...[
              TextField(
                controller: _pin,
                keyboardType: TextInputType.number,
                maxLength: 8,
                decoration: const InputDecoration(labelText: 'Pairing code'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.liveConsent),
                value: _consent,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _consent = value == true),
              ),
              FilledButton(
                onPressed: !_consent || _busy ? null : _pair,
                child: const Text('Open test ticket'),
              ),
              if (_error != null) Text(_error!),
            ] else ...[
              ProviderScope(
                overrides: [dioProvider.overrideWithValue(_traveler!)],
                child: LocationSharing(reservationId: _booking!),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ProviderScope(
                      overrides: [dioProvider.overrideWithValue(_agency!)],
                      child: TravelerMap(tripId: _trip!),
                    ),
                  ),
                ),
                icon: const Icon(Icons.map_outlined),
                label: Text(l.liveMap),
              ),
              const SizedBox(height: 12),
              const Text(
                'My phone is your test traveler. Demo companion stays in the non-sharing list. Use the notification to stop while viewing the map.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
