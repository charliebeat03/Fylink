import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:basic_utils/basic_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/device_identity.dart';
import 'package:fylink/src/security/pairing_handshake.dart';

void main() {

  test('certificate SubjectPublicKeyInfo matches the identity private key', () {
    final client = DeviceIdentity.generate();
    final parsed = X509Utils.x509CertificateFromPem(client.certificatePem);
    final info = parsed.tbsCertificate!.subjectPublicKeyInfo;
    final hex = info.bytes!;
    final der = Uint8List.fromList(List<int>.generate(
      hex.length ~/ 2,
      (index) => int.parse(hex.substring(index * 2, index * 2 + 2), radix: 16),
    ));
    final publicKey = CryptoUtils.rsaPublicKeyFromDERBytes(der);
    final privateModulus = CryptoUtils.getModulusFromRSAPrivateKeyPem(client.privateKeyPem);
    expect(publicKey.modulus, privateModulus);
    expect(publicKey.exponent, BigInt.from(info.exponent!));
  });

  test('device ID is independent of the certificate fingerprint', () {
    final one = DeviceIdentity.generate();
    final two = DeviceIdentity.generate();
    expect(one.deviceId, matches(RegExp(r'^[0-9a-f-]{36}
    final nonce = Uint8List(32)..fillRange(0, 32, 0x11);
    final fingerprint = Uint8List(32)..fillRange(0, 32, 0x22);
    final bytes = PairingHandshake.challengeBytes(
      nonce: nonce,
      serverFingerprint: fingerprint,
    );
    expect(bytes.length, 'FYLINK-PAIR-V1'.length + 64);
    expect(bytes.take(14), 'FYLINK-PAIR-V1'.codeUnits);
    expect(bytes.sublist(14, 46), nonce);
    expect(bytes.sublist(46), fingerprint);
  });

  test('rejects TLS certificate substitution in hello', () {
    expect(
      () => PairingHandshake.validateTlsHelloCertificate(
        tlsCertificateDer: [1, 2, 3],
        helloCertificateDer: [1, 2, 4],
      ),
      throwsFormatException,
    );
    expect(
      () => PairingHandshake.validateTlsHelloCertificate(
        tlsCertificateDer: [1, 2, 3],
        helloCertificateDer: [1, 2, 3],
      ),
      returnsNormally,
    );
  });

  test('verifies RSA client proof and rejects altered challenge or signature', () {
    final client = DeviceIdentity.generate();
    final server = DeviceIdentity.generate();
    final nonce = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    final serverFingerprint = Uint8List.fromList(
      sha256.convert(server.certificateDer).bytes,
    );
    final signature = client.signPairingChallenge(nonce, serverFingerprint);
    final parsed = X509Utils.x509CertificateFromPem(client.certificatePem);
    final info = parsed.tbsCertificate!.subjectPublicKeyInfo;
    final spkiHex = info.bytes!;
    final spkiDer = Uint8List.fromList(List<int>.generate(
      spkiHex.length ~/ 2,
      (index) => int.parse(spkiHex.substring(index * 2, index * 2 + 2), radix: 16),
    ));
    final parsedPublicKey = CryptoUtils.rsaPublicKeyFromDERBytes(spkiDer);
    expect({'RSA', 'rsaEncryption'}, contains(info.algorithmReadableName));
    expect(info.length, 2048);
    expect(
      CryptoUtils.rsaVerify(
        parsedPublicKey,
        PairingHandshake.challengeBytes(
          nonce: nonce,
          serverFingerprint: serverFingerprint,
        ),
        signature,
        algorithm: 'SHA-256/RSA',
      ),
      isTrue,
    );

    expect(
      PairingHandshake.verifyClientProof(
        clientCertificateDer: client.certificateDer,
        nonce: nonce,
        serverCertificateDer: server.certificateDer,
        signature: signature,
      ),
      isTrue,
    );
    final alteredSignature = Uint8List.fromList(signature)..[0] ^= 0x01;
    final alteredNonce = Uint8List.fromList(nonce)..[0] ^= 0x01;
    expect(
      PairingHandshake.verifyClientProof(
        clientCertificateDer: client.certificateDer,
        nonce: alteredNonce,
        serverCertificateDer: server.certificateDer,
        signature: signature,
      ),
      isFalse,
    );
    expect(
      PairingHandshake.verifyClientProof(
        clientCertificateDer: client.certificateDer,
        nonce: nonce,
        serverCertificateDer: server.certificateDer,
        signature: alteredSignature,
      ),
      isFalse,
    );
  });

  test('validates a complete pair_begin envelope and rejects fingerprint tampering', () {
    final client = DeviceIdentity.generate();
    final server = DeviceIdentity.generate();
    final nonce = Uint8List.fromList(List<int>.generate(32, (i) => 255 - i));
    final serverFingerprint = Uint8List.fromList(
      sha256.convert(server.certificateDer).bytes,
    );
    final message = <String, dynamic>{
      'v': 1,
      'type': 'pair_begin',
      'id': '12345678-1234-4234-8234-123456789abc',
      'body': {
        'certificateDer': base64Encode(client.certificateDer),
        'fingerprint': client.fingerprint,
        'deviceId': client.deviceId,
        'displayName': 'Android de prueba',
        'platform': 'android',
        'signature': base64Encode(
          client.signPairingChallenge(nonce, serverFingerprint),
        ),
      },
    };

    final peer = PairingHandshake.validatePairBegin(
      message: message,
      nonce: nonce,
      serverCertificateDer: server.certificateDer,
    );
    expect(peer['fingerprint'], client.fingerprint);
    expect(peer['deviceId'], client.deviceId);
    expect(peer['displayName'], 'Android de prueba');
    expect(peer['platform'], 'android');
    expect(peer['certificateDer'], client.certificateDer);

    final badBody = Map<String, dynamic>.from(message['body'] as Map)
      ..['fingerprint'] = 'sha256:${List.filled(64, '0').join()}';
    final badMessage = Map<String, dynamic>.from(message)..['body'] = badBody;
    expect(
      () => PairingHandshake.validatePairBegin(
        message: badMessage,
        nonce: nonce,
        serverCertificateDer: server.certificateDer,
      ),
      throwsFormatException,
    );
  });
}
)));
    expect(one.deviceId, isNot(one.fingerprint));
    expect(one.deviceId, isNot(two.deviceId));
  });

  test('challenge bytes follow the v1 domain-separated layout', () {
    final nonce = Uint8List(32)..fillRange(0, 32, 0x11);
    final fingerprint = Uint8List(32)..fillRange(0, 32, 0x22);
    final bytes = PairingHandshake.challengeBytes(
      nonce: nonce,
      serverFingerprint: fingerprint,
    );
    expect(bytes.length, 'FYLINK-PAIR-V1'.length + 64);
    expect(bytes.take(14), 'FYLINK-PAIR-V1'.codeUnits);
    expect(bytes.sublist(14, 46), nonce);
    expect(bytes.sublist(46), fingerprint);
  });

  test('rejects TLS certificate substitution in hello', () {
    expect(
      () => PairingHandshake.validateTlsHelloCertificate(
        tlsCertificateDer: [1, 2, 3],
        helloCertificateDer: [1, 2, 4],
      ),
      throwsFormatException,
    );
    expect(
      () => PairingHandshake.validateTlsHelloCertificate(
        tlsCertificateDer: [1, 2, 3],
        helloCertificateDer: [1, 2, 3],
      ),
      returnsNormally,
    );
  });

  test('verifies RSA client proof and rejects altered challenge or signature', () {
    final client = DeviceIdentity.generate();
    final server = DeviceIdentity.generate();
    final nonce = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    final serverFingerprint = Uint8List.fromList(
      sha256.convert(server.certificateDer).bytes,
    );
    final signature = client.signPairingChallenge(nonce, serverFingerprint);
    final parsed = X509Utils.x509CertificateFromPem(client.certificatePem);
    final info = parsed.tbsCertificate!.subjectPublicKeyInfo;
    final spkiHex = info.bytes!;
    final spkiDer = Uint8List.fromList(List<int>.generate(
      spkiHex.length ~/ 2,
      (index) => int.parse(spkiHex.substring(index * 2, index * 2 + 2), radix: 16),
    ));
    final parsedPublicKey = CryptoUtils.rsaPublicKeyFromDERBytes(spkiDer);
    expect({'RSA', 'rsaEncryption'}, contains(info.algorithmReadableName));
    expect(info.length, 2048);
    expect(
      CryptoUtils.rsaVerify(
        parsedPublicKey,
        PairingHandshake.challengeBytes(
          nonce: nonce,
          serverFingerprint: serverFingerprint,
        ),
        signature,
        algorithm: 'SHA-256/RSA',
      ),
      isTrue,
    );

    expect(
      PairingHandshake.verifyClientProof(
        clientCertificateDer: client.certificateDer,
        nonce: nonce,
        serverCertificateDer: server.certificateDer,
        signature: signature,
      ),
      isTrue,
    );
    final alteredSignature = Uint8List.fromList(signature)..[0] ^= 0x01;
    final alteredNonce = Uint8List.fromList(nonce)..[0] ^= 0x01;
    expect(
      PairingHandshake.verifyClientProof(
        clientCertificateDer: client.certificateDer,
        nonce: alteredNonce,
        serverCertificateDer: server.certificateDer,
        signature: signature,
      ),
      isFalse,
    );
    expect(
      PairingHandshake.verifyClientProof(
        clientCertificateDer: client.certificateDer,
        nonce: nonce,
        serverCertificateDer: server.certificateDer,
        signature: alteredSignature,
      ),
      isFalse,
    );
  });

  test('validates a complete pair_begin envelope and rejects fingerprint tampering', () {
    final client = DeviceIdentity.generate();
    final server = DeviceIdentity.generate();
    final nonce = Uint8List.fromList(List<int>.generate(32, (i) => 255 - i));
    final serverFingerprint = Uint8List.fromList(
      sha256.convert(server.certificateDer).bytes,
    );
    final message = <String, dynamic>{
      'v': 1,
      'type': 'pair_begin',
      'id': '12345678-1234-4234-8234-123456789abc',
      'body': {
        'certificateDer': base64Encode(client.certificateDer),
        'fingerprint': client.fingerprint,
        'deviceId': client.deviceId,
        'displayName': 'Android de prueba',
        'platform': 'android',
        'signature': base64Encode(
          client.signPairingChallenge(nonce, serverFingerprint),
        ),
      },
    };

    final peer = PairingHandshake.validatePairBegin(
      message: message,
      nonce: nonce,
      serverCertificateDer: server.certificateDer,
    );
    expect(peer['fingerprint'], client.fingerprint);
    expect(peer['deviceId'], client.deviceId);
    expect(peer['displayName'], 'Android de prueba');
    expect(peer['platform'], 'android');
    expect(peer['certificateDer'], client.certificateDer);

    final badBody = Map<String, dynamic>.from(message['body'] as Map)
      ..['fingerprint'] = 'sha256:${List.filled(64, '0').join()}';
    final badMessage = Map<String, dynamic>.from(message)..['body'] = badBody;
    expect(
      () => PairingHandshake.validatePairBegin(
        message: badMessage,
        nonce: nonce,
        serverCertificateDer: server.certificateDer,
      ),
      throwsFormatException,
    );
  });
}
