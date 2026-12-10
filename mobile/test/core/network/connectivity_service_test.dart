import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'resume checks connectivity without refreshing healthy screens',
    () async {
      final service = ConnectivityService(
        initialStatus: SafraConnection.online,
        checkInterfaces: () async => [ConnectivityResult.wifi],
        checkBackend: () async => true,
      );
      addTearDown(service.close);
      service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(service.refreshRequests, 0);
      expect(service.restorations, 0);
    },
  );

  test(
    'API failure on unchanged Wi-Fi reports an outage and success restores it',
    () {
      final service = ConnectivityService(
        initialStatus: SafraConnection.online,
      );
      addTearDown(service.close);
      service.reportRequestFailure();
      expect(service.status, SafraConnection.backendUnavailable);
      expect(service.showingSavedData, isTrue);
      expect(service.canUseBackend, isTrue);
      service.reportRequestSuccess();
      expect(service.status, SafraConnection.online);
      expect(service.restorations, 1);
      service.reportRequestSuccess();
      expect(service.restorations, 1);
    },
  );

  test(
    'a failed health probe does not displace a working API connection',
    () async {
      final service = ConnectivityService(
        initialStatus: SafraConnection.online,
        checkInterfaces: () async => [ConnectivityResult.wifi],
        checkBackend: () async => false,
      );
      addTearDown(service.close);
      await service.check();
      expect(service.status, SafraConnection.online);
      expect(service.refreshRequests, 0);
      service.reportRequestFailure();
      expect(service.status, SafraConnection.backendUnavailable);
    },
  );

  test(
    'distinguishes no interface, unreachable backend, and recovery',
    () async {
      var interfaces = <ConnectivityResult>[ConnectivityResult.none];
      var backend = false;
      final service = ConnectivityService(
        checkInterfaces: () async => interfaces,
        interfaceChanges: const Stream.empty(),
        checkBackend: () async => backend,
      );
      addTearDown(service.close);
      await service.check();
      expect(service.status, SafraConnection.offline);
      expect(service.canUseBackend, isFalse);

      interfaces = [ConnectivityResult.wifi];
      await service.check();
      expect(service.status, SafraConnection.backendUnavailable);
      expect(service.canUseBackend, isTrue);
      backend = true;
      await service.check();
      expect(service.status, SafraConnection.online);
      expect(service.restorations, 1);
      service.setSynchronizing(true);
      expect(service.status, SafraConnection.syncing);
      await service.check();
      expect(service.status, SafraConnection.syncing);
      service.setSynchronizing(false);
      expect(service.status, SafraConnection.online);
      await service.check();
      expect(service.restorations, 1);
    },
  );

  test('interface changes trigger a debounced reachability check', () async {
    final changes = StreamController<List<ConnectivityResult>>.broadcast();
    addTearDown(changes.close);
    var interfaces = <ConnectivityResult>[ConnectivityResult.none];
    var probes = 0;
    final service = ConnectivityService(
      checkInterfaces: () async => interfaces,
      interfaceChanges: changes.stream,
      checkBackend: () async {
        probes++;
        return true;
      },
    );
    addTearDown(service.close);
    service.start();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    interfaces = [ConnectivityResult.mobile];
    changes.add(interfaces);
    changes.add([ConnectivityResult.wifi]);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    expect(service.status, SafraConnection.online);
    expect(probes, 1);
  });
}
