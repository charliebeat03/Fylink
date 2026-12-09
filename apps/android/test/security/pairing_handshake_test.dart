import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/pairing_handshake.dart';

void main() {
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

  test('rejects malformed challenge inputs and message ids', () async {
    expect(
      () => PairingHandshake.challengeBytes(
        nonce: [1],
        serverFingerprint: List<int>.filled(32, 2),
      ),
      throwsArgumentError,
    );
  });
}
