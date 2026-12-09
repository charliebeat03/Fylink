import 'dart:convert';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pointycastle/asymmetric/api.dart';

/// Per-installation identity used by the Fylink TLS and pairing layer.
///
/// Private material is stored using the platform secure-storage backend.
/// Do not log either PEM value or include it in diagnostics.
class DeviceIdentity {
  const DeviceIdentity({
    required this.certificatePem,
    required this.privateKeyPem,
  });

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

    // If either half is missing, rotate the pair instead of combining mismatched material.
    final pair = CryptoUtils.generateRSAKeyPair(keySize: 2048);
    final privateRsa = pair.privateKey as RSAPrivateKey;
    final publicRsa = pair.publicKey as RSAPublicKey;
    final csr = X509Utils.generateRsaCsrPem(
      {'CN': 'Fylink Local Device'},
      privateRsa,
      publicRsa,
    );
    final newCertificate = X509Utils.generateSelfSignedCertificate(
      privateRsa,
      csr,
      3650,
    );
    final newPrivateKey = CryptoUtils.encodeRSAPrivateKeyToPem(privateRsa);

    await storage.write(key: _certificateKey, value: newCertificate);
    await storage.write(key: _privateKeyKey, value: newPrivateKey);

    return DeviceIdentity(
      certificatePem: newCertificate,
      privateKeyPem: newPrivateKey,
    );
  }

  SecurityContextMaterial toTlsMaterial() => SecurityContextMaterial(
        certificateBytes: Uint8List.fromList(utf8.encode(certificatePem)),
        privateKeyBytes: Uint8List.fromList(utf8.encode(privateKeyPem)),
      );
}

class SecurityContextMaterial {
  const SecurityContextMaterial({
    required this.certificateBytes,
    required this.privateKeyBytes,
  });

  final Uint8List certificateBytes;
  final Uint8List privateKeyBytes;
}
