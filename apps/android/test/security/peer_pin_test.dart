import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/peer_pin_store.dart';

void main() {
  const valid = <String, Object?>{
    'deviceId': '12345678-1234-4234-8234-123456789abc',
    'displayName': 'Mi PC',
    'platform': 'windows',
    'fingerprint': 'sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    'pairedAt': '2026-12-09T00:00:00.000Z',
  };

  test('parses and serializes a valid peer pin', () {
    final pin = PeerPin.fromJson(valid);
    expect(pin.displayName, 'Mi PC');
    expect(pin.platform, 'windows');
    expect(PeerPin.fromJson(pin.toJson()).fingerprint, valid['fingerprint']);
  });

  test('rejects malformed or unsupported peer identities', () {
    expect(
      () => PeerPin.fromJson({...valid, 'fingerprint': 'sha256:123'}),
      throwsFormatException,
    );
    expect(
      () => PeerPin.fromJson({...valid, 'platform': 'unknown'}),
      throwsFormatException,
    );
    expect(
      () => PeerPin.fromJson({...valid, 'deviceId': 'not-a-uuid'}),
      throwsFormatException,
    );
  });
}
