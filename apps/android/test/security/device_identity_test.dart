import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/device_identity.dart';

void main() {
  test('creates a self-signed identity usable by the TLS stack', () {
    final identity = DeviceIdentity.generate();
    expect(identity.certificatePem, contains('BEGIN CERTIFICATE'));
    expect(identity.privateKeyPem, contains('PRIVATE KEY'));
    expect(identity.certificateDer, isNotEmpty);
    expect(identity.fingerprint, startsWith('sha256:'));
    expect(() => identity.createServerContext(), returnsNormally);
  });

  test('signs the Fylink pairing challenge with a 2048-bit RSA key', () {
    final identity = DeviceIdentity.generate();
    final signature = identity.signPairingChallenge(
      Uint8List(32)..fillRange(0, 32, 0x11),
      Uint8List(32)..fillRange(0, 32, 0x22),
    );
    expect(signature.length, 256);
  });
}
