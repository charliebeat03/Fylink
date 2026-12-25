import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Implements the byte-exact Fylink v1 six-digit short authentication string.
class PairingSas {
  static String calculate({
    required List<int> localCertificateFingerprint,
    required List<int> remoteCertificateFingerprint,
    required List<int> nonce,
  }) {
    if (localCertificateFingerprint.length != 32 ||
        remoteCertificateFingerprint.length != 32 ||
        nonce.length != 32) {
      throw ArgumentError('Fingerprints and nonce must each contain 32 bytes.');
    }
    final local = Uint8List.fromList(localCertificateFingerprint);
    final remote = Uint8List.fromList(remoteCertificateFingerprint);
    final comparison = _compare(local, remote);
    final lower = comparison <= 0 ? local : remote;
    final upper = comparison <= 0 ? remote : local;
    final prefix = utf8.encode('FYLINK-SAS-V1');
    final input = Uint8List(prefix.length + 96)
      ..setRange(0, prefix.length, prefix)
      ..setRange(prefix.length, prefix.length + 32, lower)
      ..setRange(prefix.length + 32, prefix.length + 64, upper)
      ..setRange(prefix.length + 64, prefix.length + 96, nonce);
    final digest = sha256.convert(input).bytes;
    final number = ByteData.sublistView(Uint8List.fromList(digest))
            .getUint32(0, Endian.big) %
        1000000;
    return number.toString().padLeft(6, '0');
  }

  static int _compare(Uint8List a, Uint8List b) {
    for (var i = 0; i < 32; i++) {
      if (a[i] != b[i]) return a[i].compareTo(b[i]);
    }
    return 0;
  }
}
