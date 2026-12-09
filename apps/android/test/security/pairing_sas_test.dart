import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/pairing_sas.dart';

void main() {
  test('matches the shared Fylink v1 SAS vector', () {
    final first = Uint8List.fromList(List<int>.generate(32, (i) => i));
    final second = Uint8List.fromList(List<int>.generate(32, (i) => i + 32));
    final nonce = Uint8List(32)..fillRange(0, 32, 0xaa);
    expect(
      PairingSas.calculate(
        localCertificateFingerprint: first,
        remoteCertificateFingerprint: second,
        nonce: nonce,
      ),
      '945779',
    );
    expect(
      PairingSas.calculate(
        localCertificateFingerprint: second,
        remoteCertificateFingerprint: first,
        nonce: nonce,
      ),
      '945779',
    );
  });

  test('rejects malformed SAS inputs', () {
    expect(
      () => PairingSas.calculate(
        localCertificateFingerprint: [1],
        remoteCertificateFingerprint: List<int>.filled(32, 2),
        nonce: List<int>.filled(32, 3),
      ),
      throwsArgumentError,
    );
  });
}
