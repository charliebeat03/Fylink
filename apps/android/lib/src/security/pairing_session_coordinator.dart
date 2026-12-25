import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../network/fylink_frame_codec.dart';
import '../network/fylink_frame_stream.dart';
import 'device_identity.dart';
import 'pairing_approval.dart';
import 'pairing_handshake.dart';
import 'pairing_sas.dart';
import 'peer_pin_store.dart';

typedef PairingSessionReady = void Function(PairingSessionGate gate, FylinkFrameStreamReader reader, FylinkFrameStreamWriter writer);

typedef PairingConsent = Future<bool> Function({
  required String displayName,
  required String platform,
  required String sas,
  required bool knownPeer,
});

/// Runs the bilateral v1 pairing state machine on an established TLS socket.
/// Discovery is deliberately not accepted here as proof of identity.
class PairingSessionCoordinator {
  PairingSessionCoordinator({
    required this.identity,
    required this.pinStore,
    required this.displayName,
    required this.platform,
    this.timeout = const Duration(seconds: 30),
  }) {
    if (displayName.trim().isEmpty || displayName.length > 64 ||
        (platform != 'android' && platform != 'windows')) {
      throw ArgumentError('Invalid local Fylink identity metadata.');
    }
  }

  final DeviceIdentity identity;
  final PeerPinStore pinStore;
  final String displayName;
  final String platform;
  final Duration timeout;

  Future<PairingSessionGate> join({
    required SecureSocket socket,
    required PairingConsent requestConsent,
    PairingSessionReady? onPaired,
  }) async {
    final reader = FylinkFrameStreamReader(socket);
    final writer = FylinkFrameStreamWriter(socket);
    try {
      final hello = await _readExpected(reader, 'hello');
      final tlsCertificate = socket.peerCertificate;
      if (tlsCertificate == null) {
        throw const FormatException('TLS peer certificate is unavailable.');
      }
      final server = PairingHandshake.validateServerHello(
        message: hello,
        tlsCertificateDer: tlsCertificate.der,
      );
      final nonce = server['nonce'] as List<int>;
      final serverCertificate = server['certificateDer'] as List<int>;
      final serverId = server['deviceId'] as String;
      final serverFingerprint = server['fingerprint'] as String;
      await pinStore.ensureFingerprintUnchanged(
        deviceId: serverId,
        fingerprint: serverFingerprint,
      );
      final knownPeer = await pinStore.findByDeviceId(serverId) != null;

      final localBegin = await PairingHandshake(
        identity: identity,
        pinStore: pinStore,
      ).createPairBegin(
        messageId: _uuid(),
        nonce: nonce,
        serverCertificateDer: serverCertificate,
        displayName: displayName,
        platform: platform,
      );
      writer.writeJson(localBegin);

      final remoteBegin = await _readExpected(reader, 'pair_begin');
      final peer = PairingHandshake.validatePairBegin(
        message: remoteBegin,
        nonce: nonce,
        serverCertificateDer: identity.certificateDer,
      );
      if (peer['deviceId'] != serverId || peer['fingerprint'] != serverFingerprint ||
          !_bytesEqual(peer['certificateDer'] as List<int>, serverCertificate)) {
        throw const FormatException('The TLS peer, hello and pair_begin identities differ.');
      }
      final sas = _sas(serverCertificate, identity.certificateDer, nonce);
      final approved = await requestConsent(
        displayName: server['displayName'] as String,
        platform: server['platform'] as String,
        sas: sas,
        knownPeer: knownPeer,
      ).timeout(timeout);

      final approval = PairingApproval(
        peer: _pin(
          deviceId: serverId,
          displayName: server['displayName'] as String,
          platform: server['platform'] as String,
          fingerprint: serverFingerprint,
        ),
        persistPeer: pinStore.saveApprovedPeer,
      );
      await approval.confirmLocal(approved);
      writer.writeJson(_envelope('pair_confirm', {
        'approved': approved,
        'sas': sas,
      }));

      final remoteConfirm = await _readExpected(reader, 'pair_confirm');
      _validateConfirm(remoteConfirm, sas);
      if (!approval.isRejected) {
        await approval.confirmRemote(remoteConfirm['body']['approved'] as bool);
      }
      if (!approval.isPaired) {
        writer.writeJson(_envelope('pair_result', {'status': 'rejected'}));
        throw StateError('Pairing was rejected by one of the devices.');
      }

      writer.writeJson(_envelope('pair_result', {'status': 'paired'}));
      final remoteResult = await _readExpected(reader, 'pair_result');
      if (remoteResult['body']['status'] != 'paired') {
        throw StateError('Remote device did not confirm the paired state.');
      }
      final gate = PairingSessionGate(approval);
      if (!gate.allowsBinary() || !gate.allowsControl('transfer_offer')) {
        throw StateError('Pairing gate did not open after mutual approval.');
      }
      onPaired?.call(gate, reader, writer);
      return gate;
    } catch (_) {
      socket.destroy();
      rethrow;
    } finally {
      if (onPaired == null) await reader.close();
    }
  }

  Future<PairingSessionGate> host({
    required SecureSocket socket,
    required int tcpPort,
    required PairingConsent requestConsent,
    PairingSessionReady? onPaired,
  }) async {
    final reader = FylinkFrameStreamReader(socket);
    final writer = FylinkFrameStreamWriter(socket);
    try {
      final hello = PairingHandshake(
        identity: identity,
        pinStore: pinStore,
      ).createServerHello(
        displayName: displayName,
        tcpPort: tcpPort,
        platform: platform,
      );
      writer.writeJson(hello);
      final helloBody = hello['body'] as Map<String, Object?>;
      final nonce = base64Decode(helloBody['nonce'] as String);

      final remoteBegin = await _readExpected(reader, 'pair_begin');
      final peer = PairingHandshake.validatePairBegin(
        message: remoteBegin,
        nonce: nonce,
        serverCertificateDer: identity.certificateDer,
      );
      final peerId = peer['deviceId'] as String;
      final peerFingerprint = peer['fingerprint'] as String;
      await pinStore.ensureFingerprintUnchanged(
        deviceId: peerId,
        fingerprint: peerFingerprint,
      );
      final knownPeer = await pinStore.findByDeviceId(peerId) != null;

      final localBegin = await PairingHandshake(
        identity: identity,
        pinStore: pinStore,
      ).createPairBegin(
        messageId: _uuid(),
        nonce: nonce,
        serverCertificateDer: peer['certificateDer'] as List<int>,
        displayName: displayName,
        platform: platform,
      );
      writer.writeJson(localBegin);

      final sas = _sas(identity.certificateDer, peer['certificateDer'] as List<int>, nonce);
      final approved = await requestConsent(
        displayName: peer['displayName'] as String,
        platform: peer['platform'] as String,
        sas: sas,
        knownPeer: knownPeer,
      ).timeout(timeout);
      final approval = PairingApproval(
        peer: _pin(
          deviceId: peerId,
          displayName: peer['displayName'] as String,
          platform: peer['platform'] as String,
          fingerprint: peerFingerprint,
        ),
        persistPeer: pinStore.saveApprovedPeer,
      );
      await approval.confirmLocal(approved);
      writer.writeJson(_envelope('pair_confirm', {'approved': approved, 'sas': sas}));

      final remoteConfirm = await _readExpected(reader, 'pair_confirm');
      _validateConfirm(remoteConfirm, sas);
      if (!approval.isRejected) {
        await approval.confirmRemote(remoteConfirm['body']['approved'] as bool);
      }
      if (!approval.isPaired) {
        writer.writeJson(_envelope('pair_result', {'status': 'rejected'}));
        throw StateError('Pairing was rejected by one of the devices.');
      }

      writer.writeJson(_envelope('pair_result', {'status': 'paired'}));
      final remoteResult = await _readExpected(reader, 'pair_result');
      if (remoteResult['body']['status'] != 'paired') {
        throw StateError('Remote device did not confirm the paired state.');
      }
      final gate = PairingSessionGate(approval);
      if (!gate.allowsBinary() || !gate.allowsControl('transfer_offer')) {
        throw StateError('Pairing gate did not open after mutual approval.');
      }
      onPaired?.call(gate, reader, writer);
      return gate;
    } catch (_) {
      socket.destroy();
      rethrow;
    } finally {
      if (onPaired == null) await reader.close();
    }
  }

  Future<Map<String, dynamic>> _readExpected(
    FylinkFrameStreamReader reader,
    String expectedType,
  ) async {
    final bytes = await reader.readFrame().timeout(timeout);
    final frame = FylinkFrameCodec.decodeFrame(bytes);
    if (frame is! JsonFylinkFrame) {
      throw const FormatException('Binary data is forbidden before pairing.');
    }
    final message = frame.message;
    if (message['v'] != 1 || message['type'] != expectedType ||
        message['id'] is! String || !_isUuid(message['id'] as String)) {
      throw FormatException('Expected $expectedType with a valid v1 message ID.');
    }
    return message;
  }

  static void _validateConfirm(Map<String, dynamic> message, String sas) {
    final body = message['body'];
    if (body is! Map<String, dynamic> || body['approved'] is! bool ||
        body['sas'] != sas || !RegExp(r'^\d{6}$').hasMatch(body['sas'] as String? ?? '')) {
      throw const FormatException('Invalid or mismatched pairing confirmation.');
    }
  }

  static bool _bytesEqual(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a[i] ^ b[i];
    }
    return difference == 0;
  }

  static String _sas(List<int> a, List<int> b, List<int> nonce) =>
      PairingSas.calculate(
        localCertificateFingerprint: sha256.convert(a).bytes,
        remoteCertificateFingerprint: sha256.convert(b).bytes,
        nonce: nonce,
      );

  static PeerPin _pin({
    required String deviceId,
    required String displayName,
    required String platform,
    required String fingerprint,
  }) => PeerPin(
    deviceId: deviceId,
    displayName: displayName,
    platform: platform,
    fingerprint: fingerprint,
    pairedAt: DateTime.now().toUtc(),
  );

  static Map<String, Object?> _envelope(String type, Map<String, Object?> body) => {
    'v': 1,
    'type': type,
    'id': _uuid(),
    'body': body,
  };

  static bool _isUuid(String value) => RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  ).hasMatch(value);

  static String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
