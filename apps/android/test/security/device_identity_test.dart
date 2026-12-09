import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/device_identity.dart';

void main() {
  test('creates a self-signed identity usable by the TLS stack', () {
    final identity = DeviceIdentity.generate();
    expect(identity.certificatePem, contains('BEGIN CERTIFICATE'));
    expect(identity.privateKeyPem, contains('PRIVATE KEY'));
    expect(() => identity.createServerContext(), returnsNormally);
  });
}
