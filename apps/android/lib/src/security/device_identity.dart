import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pointycastle/asymmetric/api.dart';

/// Per-installation identity used by Fylink TLS and pairing.
/// Never log private material or include it in diagnostics.
class DeviceIdentity {
  const DeviceIdentity({required this.certificatePem, required this.privateKeyPem});

  static const _certificateKey = 'fylink.identity.certificate.v1';
  static const _privateKeyKey = 'fylink.identity.private-key.v1';

  final String certificatePem;
  final String privateKeyPem;

  static Future<DeviceIdentity> loadOrCreate({
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) async {
    final certificate = await storage.read(key: _certificateKey);
    final privateKey = await storage.read(key: _privateKeyKey);
    if (certificate != null && privateKey != null) {
      return DeviceIdentity(certificatePem: certificate, privateKeyPem: privateKey);
    }

    final generated = generate();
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
    return DeviceIdentity(certificatePem: certificate, privateKeyPem: privateKey);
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
