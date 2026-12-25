import 'peer_pin_store.dart';

enum PairingApprovalState {
  awaitingConfirmation,
  awaitingMutualApproval,
  paired,
  rejected,
}

/// Persists a peer pin only after both endpoints have explicitly approved the
/// same SAS. The persistence callback is injectable for deterministic tests.
class PairingApproval {
  PairingApproval({
    required this.peer,
    required Future<void> Function(PeerPin peer) persistPeer,
  }) : _persistPeer = persistPeer;

  final PeerPin peer;
  final Future<void> Function(PeerPin peer) _persistPeer;

  bool _localConfirmed = false;
  bool _remoteConfirmed = false;
  bool _rejected = false;
  bool _persisted = false;
  Future<void>? _persisting;

  PairingApprovalState get state {
    if (_rejected) return PairingApprovalState.rejected;
    if (_persisted) return PairingApprovalState.paired;
    if (_localConfirmed || _remoteConfirmed) {
      return PairingApprovalState.awaitingMutualApproval;
    }
    return PairingApprovalState.awaitingConfirmation;
  }

  bool get isPaired => _persisted && !_rejected;
  bool get isRejected => _rejected;

  Future<void> confirmLocal(bool approved) async {
    _ensurePending();
    if (!approved) {
      _rejected = true;
      return;
    }
    _localConfirmed = true;
    await _persistIfMutual();
  }

  Future<void> confirmRemote(bool approved) async {
    _ensurePending();
    if (!approved) {
      _rejected = true;
      return;
    }
    _remoteConfirmed = true;
    await _persistIfMutual();
  }

  Future<void> _persistIfMutual() async {
    if (!_localConfirmed || !_remoteConfirmed || _persisted) return;
    final pending = _persisting ??= _persistPeer(peer);
    try {
      await pending;
      _persisted = true;
    } catch (_) {
      _persisting = null;
      rethrow;
    }
  }

  void _ensurePending() {
    if (_rejected || _persisted) {
      throw StateError('Pairing approval is no longer pending.');
    }
  }
}

/// Protocol gate: no chat, transfer or binary payload may pass before the
/// mutual approval has been persisted successfully.
class PairingSessionGate {
  PairingSessionGate(this.approval);

  final PairingApproval approval;

  static const _pairingControlTypes = {
    'hello',
    'hello_ack',
    'pair_begin',
    'pair_confirm',
    'pair_result',
    'error',
    'goodbye',
  };

  bool allowsControl(String type) =>
      approval.isPaired || (!approval.isRejected && _pairingControlTypes.contains(type));

  bool allowsBinary() => approval.isPaired;
}
