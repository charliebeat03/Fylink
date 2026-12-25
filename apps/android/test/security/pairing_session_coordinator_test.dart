import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/device_identity.dart';
import 'package:fylink/src/network/fylink_frame_codec.dart';
import 'package:fylink/src/network/fylink_frame_stream.dart';
import 'package:fylink/src/network/fylink_transfer_session.dart';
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
      FylinkFrameStreamReader? hostReader, joinReader;
      FylinkFrameStreamWriter? hostWriter, joinWriter;
      final hostFuture = host.host(
        socket: hostSocket,
        tcpPort: server.port,
        onPaired: (gate, reader, writer) { hostReader = reader; hostWriter = writer; },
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
        onPaired: (gate, reader, writer) { joinReader = reader; joinWriter = writer; },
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
      joinWriter!.writeJson({'v': 1, 'type': 'ping', 'id': '00000000-0000-4000-8000-000000000001', 'body': <String, Object?>{}});
      final nextFrame = FylinkFrameCodec.decodeFrame(await hostReader!.readFrame());
      expect((nextFrame as JsonFylinkFrame).message['type'], 'ping');
      hostWriter!.writeJson({'v': 1, 'type': 'pong', 'id': '00000000-0000-4000-8000-000000000002', 'body': <String, Object?>{}});
      final response = FylinkFrameCodec.decodeFrame(await joinReader!.readFrame());
      expect((response as JsonFylinkFrame).message['type'], 'pong');

      final tempRoot = await Directory.systemTemp.createTemp('fylink-transfer-test-');
      try {
        final source = File('${tempRoot.path}/sample.bin');
        final payload = List<int>.generate(700000, (index) => index % 251);
        await source.writeAsBytes(payload, flush: true);
        final hostTransfer = FylinkTransferSession(socket: hostSocket, reader: hostReader!, writer: hostWriter!, gate: gates[0]);
        final joinTransfer = FylinkTransferSession(socket: joinSocket, reader: joinReader!, writer: joinWriter!, gate: gates[1]);
        final receive = hostTransfer.receiveFile(
          destination: Directory('${tempRoot.path}/received'),
          chooseDestination: (_) async => Directory('${tempRoot.path}/picked'),
          approve: (offer) async => offer.fileName == 'sample.bin' && offer.size == payload.length,
        );
        final send = joinTransfer.sendFile(source);
        final outcomes = await Future.wait([receive, send]);
        expect(outcomes[0].status, 'completed');
        expect(outcomes[1].status, 'completed');
        expect(outcomes[0].bytesTransferred, payload.length);
        expect(await File(outcomes[0].filePath!).readAsBytes(), payload);
        expect(outcomes[0].filePath, contains('/picked/'));

        final emptySource = File('${tempRoot.path}/empty.dat');
        await emptySource.writeAsBytes(const <int>[], flush: true);
        final receiveEmpty = hostTransfer.receiveFile(
          destination: Directory('${tempRoot.path}/received'),
          approve: (offer) async => offer.fileName == 'empty.dat' && offer.size == 0,
        );
        final sendEmpty = joinTransfer.sendFile(emptySource);
        final emptyOutcomes = await Future.wait([receiveEmpty, sendEmpty]);
        expect(emptyOutcomes[0].status, 'completed');
        expect(emptyOutcomes[0].bytesTransferred, 0);
        expect(await File(emptyOutcomes[0].filePath!).length(), 0);
      } finally {
        await tempRoot.delete(recursive: true);
      }
      await hostReader!.close();
      await joinReader!.close();
    } finally {
      hostSocket?.destroy();
      joinSocket?.destroy();
      await server.close();
    }
  }, timeout: const Timeout(Duration(seconds: 30)));
}
