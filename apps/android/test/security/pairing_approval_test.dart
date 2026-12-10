import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/security/pairing_approval.dart';
import 'package:fylink/src/security/peer_pin_store.dart';

void main() {
  PeerPin peer() => PeerPin(
    deviceId: '12345678-1234-4234-8234-123456789abc',
    displayName: 'Windows PC',
    platform: 'windows',
    fingerprint: 'sha256:${'a' * 64}',
    pairedAt: DateTime.utc(2026, 12, 10),
  );

  test('pin is not persisted until both sides confirm', () async {
    var writes = 0;
    final approval = PairingApproval(
      peer: peer(),
      persistPeer: (_) async { writes++; },
    );
    final gate = PairingSessionGate(approval);

    expect(gate.allowsControl('pair_confirm'), isTrue);
    expect(gate.allowsControl('transfer_offer'), isFalse);
    expect(gate.allowsBinary(), isFalse);

    await approval.confirmLocal(true);
    expect(writes, 0);
    expect(approval.state, PairingApprovalState.awaitingMutualApproval);
    expect(gate.allowsBinary(), isFalse);

    await approval.confirmRemote(true);
    expect(writes, 1);
    expect(approval.state, PairingApprovalState.paired);
    expect(gate.allowsControl('transfer_offer'), isTrue);
    expect(gate.allowsBinary(), isTrue);
  });

  test('a rejection permanently blocks pairing and persistence', () async {
    var writes = 0;
    final approval = PairingApproval(
      peer: peer(),
      persistPeer: (_) async { writes++; },
    );
    await approval.confirmLocal(true);
    await approval.confirmRemote(false);

    expect(approval.state, PairingApprovalState.rejected);
    expect(approval.isPaired, isFalse);
    expect(PairingSessionGate(approval).allowsBinary(), isFalse);
    expect(writes, 0);
    expect(() => approval.confirmRemote(true), throwsStateError);
  });

  test('persistence failure does not mark peer as paired', () async {
    final approval = PairingApproval(
      peer: peer(),
      persistPeer: (_) async { throw StateError('storage unavailable'); },
    );
    await approval.confirmLocal(true);
    await expectLater(approval.confirmRemote(true), throwsStateError);
    expect(approval.isPaired, isFalse);
    expect(PairingSessionGate(approval).allowsBinary(), isFalse);
  });
}
