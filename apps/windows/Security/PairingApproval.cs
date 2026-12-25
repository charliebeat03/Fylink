using System;
using System.Collections.Generic;

namespace Fylink.Windows.Security {
  public enum PairingApprovalState {
    AwaitingConfirmation,
    AwaitingMutualApproval,
    Paired,
    Rejected
  }

  /// <summary>
  /// Commits a trusted peer pin only after both local and remote SAS approval.
  /// Remote approval must be received and authenticated by the TLS session.
  /// </summary>
  public sealed class PairingApproval {
    private readonly object sync = new object();
    private readonly PeerPinRecord peer;
    private readonly Action<PeerPinRecord> persistPeer;
    private bool localConfirmed;
    private bool remoteConfirmed;
    private bool rejected;
    private bool persisted;

    public PairingApproval(PeerPinRecord peer, Action<PeerPinRecord> persistPeer) {
      this.peer = peer ?? throw new ArgumentNullException(nameof(peer));
      this.persistPeer = persistPeer ?? throw new ArgumentNullException(nameof(persistPeer));
    }

    public PairingApprovalState State {
      get {
        lock (sync) {
          if (rejected) return PairingApprovalState.Rejected;
          if (persisted) return PairingApprovalState.Paired;
          if (localConfirmed || remoteConfirmed) return PairingApprovalState.AwaitingMutualApproval;
          return PairingApprovalState.AwaitingConfirmation;
        }
      }
    }

    public bool IsPaired { get { lock (sync) return persisted && !rejected; } }
    public bool IsRejected { get { lock (sync) return rejected; } }

    public void ConfirmLocal(bool approved) {
      lock (sync) {
        EnsurePending();
        if (!approved) { rejected = true; return; }
        localConfirmed = true;
        PersistIfMutual();
      }
    }

    public void ConfirmRemote(bool approved) {
      lock (sync) {
        EnsurePending();
        if (!approved) { rejected = true; return; }
        remoteConfirmed = true;
        PersistIfMutual();
      }
    }

    private void PersistIfMutual() {
      if (!localConfirmed || !remoteConfirmed || persisted) return;
      persistPeer(peer);
      persisted = true;
    }

    private void EnsurePending() {
      if (rejected || persisted)
        throw new InvalidOperationException("Pairing approval is no longer pending.");
    }
  }

  /// <summary>Blocks application data until mutual approval is durably stored.</summary>
  public sealed class PairingSessionGate {
    private static readonly HashSet<string> PairingMessages = new HashSet<string>(
      new[] { "hello", "hello_ack", "pair_begin", "pair_confirm", "pair_result", "error", "goodbye" },
      StringComparer.Ordinal);

    private readonly PairingApproval approval;
    public PairingSessionGate(PairingApproval approval) {
      this.approval = approval ?? throw new ArgumentNullException(nameof(approval));
    }

    public bool AllowsControl(string type) {
      if (approval.IsPaired) return true;
      return !approval.IsRejected && type != null && PairingMessages.Contains(type);
    }

    public bool AllowsBinary() { return approval.IsPaired; }
  }
}
