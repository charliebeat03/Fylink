import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/device_identity.dart';
import 'package:fylink/src/security/pairing_approval.dart';
import 'package:fylink/src/security/pairing_session_coordinator.dart';
import 'package:fylink/src/security/peer_pin_store.dart';

class _MemoryPinStore extends PeerPinStore {
  final Map<String, PeerPin> records = {};

  @override
  Future<PeerPin?> findByDeviceId(String deviceId) async => records[deviceId];

  @override
  Future<void> ensureFingerprintUnchanged({
    required String deviceId,
    required String fingerprint,
  }) async {
    final existing = records[deviceId];
    if (existing != null && existing.fingerprint != fingerprint) {
      throw StateError('Known peer certificate changed.');
    }
  }

  @override
  Future<void> saveApprovedPeer(PeerPin peer) async {
    records[peer.deviceId] = peer;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('host and joiner complete TLS pairing and open both gates', () async {
    final hostIdentity = DeviceIdentity.generate();
    final joinIdentity = DeviceIdentity.generate();
    final hostPins = _MemoryPinStore();
    final joinPins = _MemoryPinStore();
    final server = await SecureServerSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
      hostIdentity.createServerContext(),
    );

    SecureSocket? hostSocket;
    SecureSocket? joinSocket;
    try {
      final accepted = server.first;
      joinSocket = await SecureSocket.connect(
        InternetAddress.loopbackIPv4,
        server.port,
        context: SecurityContext(withTrustedRoots: false),
        onBadCertificate: (_) => true,
        timeout: const Duration(seconds: 8),
      );
      hostSocket = await accepted;

      final host = PairingSessionCoordinator(
        identity: hostIdentity,
        pinStore: hostPins,
        displayName: 'Windows test',
        platform: 'windows',
        timeout: const Duration(seconds: 8),
      );
      final join = PairingSessionCoordinator(
        identity: joinIdentity,
        pinStore: joinPins,
        displayName: 'Android test',
        platform: 'android',
        timeout: const Duration(seconds: 8),
      );

      String? hostSas;
      String? joinSas;
      final hostFuture = host.host(
        socket: hostSocket,
        tcpPort: server.port,
        requestConsent: ({
          required String displayName,
          required String platform,
          required String sas,
          required bool knownPeer,
        }) async {
          hostSas = sas;
          expect(displayName, 'Android test');
          expect(platform, 'android');
          expect(knownPeer, isFalse);
          return true;
        },
      );
      final joinFuture = join.join(
        socket: joinSocket,
        requestConsent: ({
          required String displayName,
          required String platform,
          required String sas,
          required bool knownPeer,
        }) async {
          joinSas = sas;
          expect(displayName, 'Windows test');
          expect(platform, 'windows');
          expect(knownPeer, isFalse);
          return true;
        },
      );

      final gates = await Future.wait([hostFuture, joinFuture]);
      expect(hostSas, isNotNull);
      expect(joinSas, hostSas);
      expect(gates, hasLength(2));
      for (final gate in gates) {
        expect(gate.allowsBinary(), isTrue);
        expect(gate.allowsControl('transfer_offer'), isTrue);
      }
      expect(hostPins.records, hasLength(1));
      expect(joinPins.records, hasLength(1));
    } finally {
      hostSocket?.destroy();
      joinSocket?.destroy();
      await server.close();
    }
  }, timeout: const Timeout(Duration(seconds: 30)));
}
