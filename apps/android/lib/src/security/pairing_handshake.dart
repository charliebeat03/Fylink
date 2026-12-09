import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'device_identity.dart';
import 'pairing_sas.dart';
import 'peer_pin_store.dart';

/// Application-level pairing primitives for the v1 protocol.
/// TLS authenticates the server certificate; this layer binds hello to that
/// exact TLS certificate and proves the client's private-key possession.
class PairingHandshake {
  PairingHandshake({required this.identity, required this.pinStore});

  final DeviceIdentity identity;
  final PeerPinStore pinStore;

  static const protocolVersion = 1;
  static const challengePrefix = 'FYLINK-PAIR-V1';

  static Uint8List challengeBytes({
    required List<int> nonce,
    required List<int> serverFingerprint,
  }) {
    if (nonce.length != 32 || serverFingerprint.length != 32) {
      throw ArgumentError('Pairing nonce and fingerprint must be 32 bytes.');
    }
    return Uint8List.fromList([
      ...utf8.encode(challengePrefix),
      ...nonce,
      ...serverFingerprint,
    ]);
  }

  /// Rejects hello if its DER certificate differs from the certificate
  /// actually observed on the TLS socket.
  static void validateTlsHelloCertificate({
    required List<int> tlsCertificateDer,
    required List<int> helloCertificateDer,
  }) {
    if (tlsCertificateDer.isEmpty ||
        tlsCertificateDer.length != helloCertificateDer.length) {
      throw const FormatException('TLS and hello certificates do not match.');
    }
    for (var i = 0; i < tlsCertificateDer.length; i++) {
      if (tlsCertificateDer[i] != helloCertificateDer[i]) {
        throw const FormatException('TLS and hello certificates do not match.');
      }
    }
  }

  Future<Map<String, Object?>> createPairBegin({
    required String messageId,
    required List<int> nonce,
    required List<int> serverCertificateDer,
  }) async {
    if (!_isUuid(messageId)) throw ArgumentError.value(messageId, 'messageId');
    if (nonce.length != 32 || serverCertificateDer.isEmpty) {
      throw ArgumentError('Invalid server challenge.');
    }
    final serverFingerprint = sha256.convert(serverCertificateDer).bytes;
    final signature = identity.signPairingChallenge(
      Uint8List.fromList(nonce),
      Uint8List.fromList(serverFingerprint),
    );
    return {
      'v': protocolVersion,
      'type': 'pair_begin',
      'id': messageId,
      'body': {
        'certificateDer': base64Encode(identity.certificateDer),
        'fingerprint': identity.fingerprint,
        'signature': base64Encode(signature),
      },
    };
  }

  Future<bool> isKnownPeer(String fingerprint) =>
      pinStore.containsFingerprint(fingerprint);

  String calculateSas({
    required List<int> remoteCertificateDer,
    required List<int> nonce,
  }) {
    return PairingSas.calculate(
      localCertificateFingerprint: sha256.convert(identity.certificateDer).bytes,
      remoteCertificateFingerprint: sha256.convert(remoteCertificateDer).bytes,
      nonce: nonce,
    );
  }

  static bool _isUuid(String value) => RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  ).hasMatch(value);
}
