import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Per-installation identity used by Fylink TLS and pairing.
/// Never log private material or include it in diagnostics.
class DeviceIdentity {
  const DeviceIdentity({required this.deviceId, required this.certificatePem, required this.privateKeyPem});

  static const _deviceIdKey = 'fylink.identity.device-id.v1';
  static const _certificateKey = 'fylink.identity.certificate.v1';
  static const _privateKeyKey = 'fylink.identity.private-key.v1';

  final String deviceId;
  final String certificatePem;
  final String privateKeyPem;

  static Future<DeviceIdentity> loadOrCreate({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) async {
    final certificate = await storage.read(key: _certificateKey);
    final privateKey = await storage.read(key: _privateKeyKey);
    if (certificate != null && privateKey != null) {
      final savedId = await storage.read(key: _deviceIdKey);
      final id = _isUuid(savedId) ? savedId! : _newUuid();
      if (savedId != id) await storage.write(key: _deviceIdKey, value: id);
      return DeviceIdentity(deviceId: id, certificatePem: certificate, privateKeyPem: privateKey);
    }

    final generated = generate();
    await storage.write(key: _deviceIdKey, value: generated.deviceId);
    await storage.write(key: _certificateKey, value: generated.certificatePem);
    await storage.write(key: _privateKeyKey, value: generated.privateKeyPem);
    return generated;
  }

  static DeviceIdentity generate() {
    final pair = CryptoUtils.generateRSAKeyPair(keySize: 2048);
    final privateRsa = pair.privateKey as RSAPrivateKey;
    final publicRsa = pair.publicKey as RSAPublicKey;
    final csr = X509Utils.generateRsaCsrPem(
      {'CN': 'Fylink Local Device'},
      privateRsa,
      publicRsa,
    );
    final certificate = X509Utils.generateSelfSignedCertificate(privateRsa, csr, 3650);
    final privateKey = CryptoUtils.encodeRSAPrivateKeyToPem(privateRsa);
    return DeviceIdentity(deviceId: _newUuid(), certificatePem: certificate, privateKeyPem: privateKey);
  }

  static bool _isUuid(String? value) => value != null && RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12} CryptoUtils.getBytesFromPEMString(certificatePem);

  String get fingerprint => 'sha256:${sha256.convert(certificateDer)}';

  Uint8List signPairingChallenge(Uint8List nonce, Uint8List serverFingerprint) {
    final prefix = utf8.encode('FYLINK-PAIR-V1');
    final signedBytes = Uint8List(prefix.length + nonce.length + serverFingerprint.length)
      ..setRange(0, prefix.length, prefix)
      ..setRange(prefix.length, prefix.length + nonce.length, nonce)
      ..setRange(prefix.length + nonce.length, prefix.length + nonce.length + serverFingerprint.length, serverFingerprint);
    final key = CryptoUtils.rsaPrivateKeyFromPem(privateKeyPem);
    return CryptoUtils.rsaSign(key, signedBytes, algorithmName: 'SHA-256/RSA');
  }

  SecurityContext createServerContext() {
    final context = SecurityContext(withTrustedRoots: false);
    context.useCertificateChainBytes(Uint8List.fromList(utf8.encode(certificatePem)));
    context.usePrivateKeyBytes(Uint8List.fromList(utf8.encode(privateKeyPem)));
    return context;
  }
}
).hasMatch(value);
  static String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
  Uint8List get certificateDer => CryptoUtils.getBytesFromPEMString(certificatePem);

  String get fingerprint => 'sha256:${sha256.convert(certificateDer)}';

  Uint8List signPairingChallenge(Uint8List nonce, Uint8List serverFingerprint) {
    final prefix = utf8.encode('FYLINK-PAIR-V1');
    final signedBytes = Uint8List(prefix.length + nonce.length + serverFingerprint.length)
      ..setRange(0, prefix.length, prefix)
      ..setRange(prefix.length, prefix.length + nonce.length, nonce)
      ..setRange(prefix.length + nonce.length, prefix.length + nonce.length + serverFingerprint.length, serverFingerprint);
    final key = CryptoUtils.rsaPrivateKeyFromPem(privateKeyPem);
    return CryptoUtils.rsaSign(key, signedBytes, algorithmName: 'SHA-256/RSA');
  }

  SecurityContext createServerContext() {
    final context = SecurityContext(withTrustedRoots: false);
    context.useCertificateChainBytes(Uint8List.fromList(utf8.encode(certificatePem)));
    context.usePrivateKeyBytes(Uint8List.fromList(utf8.encode(privateKeyPem)));
    return context;
  }
}
