using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using Fylink.Windows.Networking;

namespace Fylink.Windows.Security {
  public sealed class PairingPeerInfo {
    public string DeviceId { get; private set; }
    public string DisplayName { get; private set; }
    public string Platform { get; private set; }
    public string Fingerprint { get; private set; }
    public PairingPeerInfo(string id, string name, string platform, string fingerprint) {
      DeviceId = id; DisplayName = name; Platform = platform; Fingerprint = fingerprint;
    }
  }

  /// <summary>Runs the bilateral pairing state machine over an established TLS stream.</summary>
  public sealed class PairingSessionCoordinator {
    private readonly DeviceIdentity identity;
    private readonly PeerPinStore pins;
    private readonly string displayName;
    private readonly string platform;
    private readonly TimeSpan timeout;
    private readonly JavaScriptSerializer serializer = new JavaScriptSerializer { MaxJsonLength = FylinkFrameCodec.MaxControlBytes, RecursionLimit = 32 };

    public PairingSessionCoordinator(DeviceIdentity identity, PeerPinStore pins, string displayName, string platform, TimeSpan? timeout = null) {
      this.identity = identity ?? throw new ArgumentNullException(nameof(identity));
      this.pins = pins ?? throw new ArgumentNullException(nameof(pins));
      if (String.IsNullOrWhiteSpace(displayName) || displayName.Length > 64 || (platform != "android" && platform != "windows"))
        throw new ArgumentException("Invalid local Fylink identity metadata.");
      this.displayName = displayName.Trim(); this.platform = platform; this.timeout = timeout ?? TimeSpan.FromSeconds(30);
    }

    public async Task<PairingSessionGate> JoinAsync(Stream stream, byte[] tlsCertificateDer,
      Func<PairingPeerInfo, string, bool, Task<bool>> consent, CancellationToken token) {
      if (stream == null || tlsCertificateDer == null || consent == null) throw new ArgumentNullException("Missing pairing input.");
      try {
        var hello = await ReadExpected(stream, "hello", token).ConfigureAwait(false);
        var server = PairingHandshake.ValidateServerHello(hello, tlsCertificateDer);
        pins.EnsureFingerprintUnchanged(server.DeviceId, server.Fingerprint);
        bool known = pins.FindByDeviceId(server.DeviceId) != null;
        await WriteJson(stream, PairingHandshake.CreatePairBegin(identity, server.Nonce, server.CertificateDer, displayName, platform), token).ConfigureAwait(false);
        var remoteBegin = await ReadExpected(stream, "pair_begin", token).ConfigureAwait(false);
        var peer = PairingHandshake.ValidatePairBegin(remoteBegin, server.Nonce, identity.Certificate.RawData);
        if (peer.DeviceId != server.DeviceId || peer.Fingerprint != server.Fingerprint ||
            !PairingHandshake.TlsCertificateMatchesHello(peer.CertificateDer, server.CertificateDer))
          throw new InvalidDataException("TLS, hello and pair_begin identities differ.");
        string sas = PairingSas.Calculate(identity.GetFingerprintBytes(), PairingHandshake.GetFingerprint(server.CertificateDer), server.Nonce);
        bool approved = await AwaitConsent(consent(new PairingPeerInfo(server.DeviceId, server.DisplayName, server.Platform, server.Fingerprint), sas, known), token).ConfigureAwait(false);
        var approval = new PairingApproval(ToPin(server.DeviceId, server.DisplayName, server.Platform, server.Fingerprint), pins.SaveApprovedPeer);
        approval.ConfirmLocal(approved);
        await WriteJson(stream, Envelope("pair_confirm", new Dictionary<string, object>{{"approved",approved},{"sas",sas}}), token).ConfigureAwait(false);
        var confirm = await ReadExpected(stream, "pair_confirm", token).ConfigureAwait(false);
        ValidateConfirm(confirm, sas);
        if (!approval.IsRejected) approval.ConfirmRemote((bool)((IDictionary<string, object>)confirm["body"])["approved"]);
        if (!approval.IsPaired) {
          await WriteJson(stream, Envelope("pair_result", new Dictionary<string, object>{{"status","rejected"}}), token).ConfigureAwait(false);
          throw new InvalidOperationException("Pairing rejected.");
        }
        await WriteJson(stream, Envelope("pair_result", new Dictionary<string, object>{{"status","paired"}}), token).ConfigureAwait(false);
        var result = await ReadExpected(stream, "pair_result", token).ConfigureAwait(false);
        if (!Object.Equals(((IDictionary<string, object>)result["body"])["status"], "paired")) throw new InvalidDataException("Remote pairing result rejected.");
        var gate = new PairingSessionGate(approval);
        if (!gate.AllowsBinary() || !gate.AllowsControl("transfer_offer")) throw new InvalidOperationException("Pairing gate did not open.");
        return gate;
      } catch { try { stream.Dispose(); } catch { } throw; }
    }

    public async Task<PairingSessionGate> HostAsync(Stream stream, int tcpPort,
      Func<PairingPeerInfo, string, bool, Task<bool>> consent, CancellationToken token) {
      if (stream == null || consent == null) throw new ArgumentNullException("Missing pairing input.");
      try {
        var hello = PairingHandshake.CreateServerHello(identity, displayName, tcpPort);
        await WriteJson(stream, hello, token).ConfigureAwait(false);
        var helloBody = (IDictionary<string, object>)hello["body"];
        byte[] nonce = Convert.FromBase64String((string)helloBody["nonce"]);
        var remoteBegin = await ReadExpected(stream, "pair_begin", token).ConfigureAwait(false);
        var peer = PairingHandshake.ValidatePairBegin(remoteBegin, nonce, identity.Certificate.RawData);
        pins.EnsureFingerprintUnchanged(peer.DeviceId, peer.Fingerprint);
        bool known = pins.FindByDeviceId(peer.DeviceId) != null;
        await WriteJson(stream, PairingHandshake.CreatePairBegin(identity, nonce, peer.CertificateDer, displayName, platform), token).ConfigureAwait(false);
        string sas = PairingSas.Calculate(identity.GetFingerprintBytes(), PairingHandshake.GetFingerprint(peer.CertificateDer), nonce);
        bool approved = await AwaitConsent(consent(new PairingPeerInfo(peer.DeviceId, peer.DisplayName, peer.Platform, peer.Fingerprint), sas, known), token).ConfigureAwait(false);
        var approval = new PairingApproval(ToPin(peer.DeviceId, peer.DisplayName, peer.Platform, peer.Fingerprint), pins.SaveApprovedPeer);
        approval.ConfirmLocal(approved);
        await WriteJson(stream, Envelope("pair_confirm", new Dictionary<string, object>{{"approved",approved},{"sas",sas}}), token).ConfigureAwait(false);
        var confirm = await ReadExpected(stream, "pair_confirm", token).ConfigureAwait(false);
        ValidateConfirm(confirm, sas);
        if (!approval.IsRejected) approval.ConfirmRemote((bool)((IDictionary<string, object>)confirm["body"])["approved"]);
        if (!approval.IsPaired) {
          await WriteJson(stream, Envelope("pair_result", new Dictionary<string, object>{{"status","rejected"}}), token).ConfigureAwait(false);
          throw new InvalidOperationException("Pairing rejected.");
        }
        await WriteJson(stream, Envelope("pair_result", new Dictionary<string, object>{{"status","paired"}}), token).ConfigureAwait(false);
        var result = await ReadExpected(stream, "pair_result", token).ConfigureAwait(false);
        if (!Object.Equals(((IDictionary<string, object>)result["body"])["status"], "paired")) throw new InvalidDataException("Remote pairing result rejected.");
        var gate = new PairingSessionGate(approval);
        if (!gate.AllowsBinary() || !gate.AllowsControl("transfer_offer")) throw new InvalidOperationException("Pairing gate did not open.");
        return gate;
      } catch { try { stream.Dispose(); } catch { } throw; }
    }

    private async Task<bool> AwaitConsent(Task<bool> consentTask, CancellationToken token) {
      if (consentTask == null) throw new InvalidOperationException("Pairing consent callback returned no task.");
      using (var timeoutCts = CancellationTokenSource.CreateLinkedTokenSource(token)) {
        Task delay = Task.Delay(timeout, timeoutCts.Token);
        Task completed = await Task.WhenAny(consentTask, delay).ConfigureAwait(false);
        if (completed != consentTask) {
          token.ThrowIfCancellationRequested();
          throw new TimeoutException("Pairing approval timed out.");
        }
        timeoutCts.Cancel();
        return await consentTask.ConfigureAwait(false);
      }
    }

    private async Task<IDictionary<string, object>> ReadExpected(Stream stream, string type, CancellationToken token) {
      using (var timeoutCts = CancellationTokenSource.CreateLinkedTokenSource(token)) {
        timeoutCts.CancelAfter(timeout);
        byte[] body = await FylinkFrameCodec.ReadFrameAsync(stream, timeoutCts.Token).ConfigureAwait(false);
        if (body.Length < 2 || body[0] != FylinkFrameCodec.JsonKind) throw new InvalidDataException("Binary data forbidden before pairing.");
        byte[] frame = new byte[body.Length + 4];
        uint len = (uint)body.Length;
        frame[0]=(byte)(len>>24); frame[1]=(byte)(len>>16); frame[2]=(byte)(len>>8); frame[3]=(byte)len;
        Buffer.BlockCopy(body,0,frame,4,body.Length);
        var message = FylinkFrameCodec.DecodeJsonFrame(frame);
        if (!Object.Equals(message["type"],type) || !(message["id"] is string) || !Guid.TryParseExact((string)message["id"],"D",out _))
          throw new InvalidDataException("Unexpected or malformed pairing message.");
        return message;
      }
    }

    private async Task WriteJson(Stream stream, IDictionary<string, object> message, CancellationToken token) {
      await FylinkFrameCodec.WriteFrameAsync(stream, FylinkFrameCodec.EncodeJson(serializer.Serialize(message)), token).ConfigureAwait(false);
    }

    private static IDictionary<string, object> Envelope(string type, IDictionary<string, object> body) =>
      new Dictionary<string, object>{{"v",1},{"type",type},{"id",Guid.NewGuid().ToString("D").ToLowerInvariant()},{"body",body}};

    private static void ValidateConfirm(IDictionary<string, object> message, string sas) {
      var body = (IDictionary<string, object>)message["body"];
      if (!(body.ContainsKey("approved") && body["approved"] is bool) || !Object.Equals(body.ContainsKey("sas") ? body["sas"] : null,sas) || !System.Text.RegularExpressions.Regex.IsMatch(sas,@"^\d{6}$"))
        throw new InvalidDataException("Invalid or mismatched pairing confirmation.");
    }

    private static PeerPinRecord ToPin(string id,string name,string platform,string fingerprint) =>
      new PeerPinRecord { DeviceId=id, DisplayName=name, Platform=platform, Fingerprint=fingerprint, PairedAt=DateTime.UtcNow.ToString("o") };
  }
}
