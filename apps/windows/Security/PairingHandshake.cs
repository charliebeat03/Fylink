using System;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;

namespace Fylink.Windows.Security {
  /// <summary>v1 hello and proof primitives for the application pairing handshake.</summary>
  public static class PairingHandshake {
    private static readonly byte[] Domain = Encoding.UTF8.GetBytes("FYLINK-PAIR-V1");

    public static IDictionary<string, object> CreateServerHello(
      DeviceIdentity identity, string displayName, int tcpPort) {
      if (identity == null) throw new ArgumentNullException(nameof(identity));
      if (String.IsNullOrWhiteSpace(displayName) || displayName.Length > 64)
        throw new ArgumentException("Display name must contain 1..64 characters.", nameof(displayName));
      if (tcpPort < 1 || tcpPort > 65535) throw new ArgumentOutOfRangeException(nameof(tcpPort));

      byte[] nonce = new byte[32];
      using (var rng = RandomNumberGenerator.Create()) rng.GetBytes(nonce);
      byte[] certificateDer = identity.Certificate.RawData;
      string fingerprint = identity.GetSha256Fingerprint();
      var body = new Dictionary<string, object> {
        { "protocolMin", 1 }, { "protocolMax", 1 }, { "deviceId", identity.DeviceId },
        { "displayName", displayName.Trim() }, { "platform", "windows" },
        { "tcpPort", tcpPort }, { "certificateDer", Convert.ToBase64String(certificateDer) },
        { "nonce", Convert.ToBase64String(nonce) },
        { "capabilities", new[] { "pairing-sas-v1", "file-transfer-v1" } }
      };
      return new Dictionary<string, object> {
        { "v", 1 }, { "type", "hello" },
        { "id", Guid.NewGuid().ToString("D").ToLowerInvariant() }, { "body", body }
      };
    }

    public static IDictionary<string, object> CreatePairBegin(
      DeviceIdentity identity, byte[] nonce, byte[] serverCertificateDer,
      string displayName, string platform) {
      if (identity == null) throw new ArgumentNullException(nameof(identity));
      if (nonce == null || nonce.Length != 32 || serverCertificateDer == null || serverCertificateDer.Length == 0)
        throw new ArgumentException("Invalid pairing challenge.");
      if (String.IsNullOrWhiteSpace(displayName) || displayName.Length > 64 ||
          (platform != "android" && platform != "windows"))
        throw new ArgumentException("Invalid local identity metadata.");
      byte[] fingerprint = GetFingerprint(serverCertificateDer);
      byte[] signature = identity.SignPairingChallenge(nonce, fingerprint);
      string ownFingerprint = identity.GetSha256Fingerprint();
      return new Dictionary<string, object> {
        { "v", 1 }, { "type", "pair_begin" },
        { "id", Guid.NewGuid().ToString("D").ToLowerInvariant() },
        { "body", new Dictionary<string, object> {
          { "certificateDer", Convert.ToBase64String(identity.Certificate.RawData) },
          { "fingerprint", ownFingerprint }, { "deviceId", identity.DeviceId },
          { "displayName", displayName.Trim() }, { "platform", platform },
          { "signature", Convert.ToBase64String(signature) }
        }}
      };
    }

    public static byte[] CreateChallenge(byte[] nonce, byte[] serverFingerprint) {
      if (nonce == null || nonce.Length != 32) throw new ArgumentException("Nonce must contain 32 bytes.", nameof(nonce));
      if (serverFingerprint == null || serverFingerprint.Length != 32) throw new ArgumentException("Fingerprint must contain 32 bytes.", nameof(serverFingerprint));
      var result = new byte[Domain.Length + 64];
      Buffer.BlockCopy(Domain, 0, result, 0, Domain.Length);
      Buffer.BlockCopy(nonce, 0, result, Domain.Length, 32);
      Buffer.BlockCopy(serverFingerprint, 0, result, Domain.Length + 32, 32);
      return result;
    }

    public static bool TlsCertificateMatchesHello(byte[] tlsCertificateDer, byte[] helloCertificateDer) {
      if (tlsCertificateDer == null || helloCertificateDer == null ||
          tlsCertificateDer.Length != helloCertificateDer.Length) return false;
      int difference = 0;
      for (int i = 0; i < tlsCertificateDer.Length; i++)
        difference |= tlsCertificateDer[i] ^ helloCertificateDer[i];
      return difference == 0;
    }

    public static bool VerifyClientProof(
      byte[] clientCertificateDer, byte[] nonce, byte[] serverFingerprint, byte[] signature) {
      if (clientCertificateDer == null || clientCertificateDer.Length == 0 ||
          clientCertificateDer.Length > 64 * 1024 || signature == null ||
          signature.Length == 0 || signature.Length > 1024) return false;
      try {
        using (var certificate = new X509Certificate2(clientCertificateDer)) {
          if (DateTime.UtcNow < certificate.NotBefore.ToUniversalTime() ||
              DateTime.UtcNow > certificate.NotAfter.ToUniversalTime()) return false;
          using (RSA publicKey = certificate.GetRSAPublicKey()) {
            if (publicKey == null || publicKey.KeySize < 2048) return false;
            return publicKey.VerifyData(CreateChallenge(nonce, serverFingerprint),
              signature, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
          }
        }
      } catch (CryptographicException) { return false; }
      catch (ArgumentException) { return false; }
    }

    public static PairBeginPeer ValidatePairBegin(
      IDictionary<string, object> message, byte[] nonce, byte[] serverCertificateDer) {
      if (message == null || !message.ContainsKey("v") || Convert.ToInt32(message["v"]) != 1 ||
          !message.ContainsKey("type") || !Object.Equals(message["type"], "pair_begin") ||
          !message.ContainsKey("id") || !(message["id"] is string) ||
          !Guid.TryParseExact((string)message["id"], "D", out _) ||
          !message.ContainsKey("body") || !(message["body"] is IDictionary<string, object>) ||
          nonce == null || nonce.Length != 32 || serverCertificateDer == null || serverCertificateDer.Length == 0)
        throw new InvalidOperationException("Invalid Fylink pair_begin envelope.");

      var body = (IDictionary<string, object>)message["body"];
      if (!body.ContainsKey("certificateDer") || !(body["certificateDer"] is string) ||
          !body.ContainsKey("fingerprint") || !(body["fingerprint"] is string) ||
          !body.ContainsKey("deviceId") || !(body["deviceId"] is string) ||
          !body.ContainsKey("displayName") || !(body["displayName"] is string) ||
          !body.ContainsKey("platform") || !(body["platform"] is string) ||
          !body.ContainsKey("signature") || !(body["signature"] is string))
        throw new InvalidOperationException("Incomplete Fylink pair_begin.");

      byte[] certificateDer, signature;
      try {
        certificateDer = Convert.FromBase64String((string)body["certificateDer"]);
        signature = Convert.FromBase64String((string)body["signature"]);
      } catch (FormatException) {
        throw new InvalidOperationException("Invalid base64 in Fylink pair_begin.");
      }
      if (certificateDer.Length == 0 || certificateDer.Length > 64 * 1024 ||
          signature.Length == 0 || signature.Length > 1024)
        throw new InvalidOperationException("Fylink pair_begin payload exceeds limits.");

      byte[] fingerprint = GetFingerprint(certificateDer);
      string fingerprintText = "sha256:" + BitConverter.ToString(fingerprint).Replace("-", "").ToLowerInvariant();
      if (!String.Equals((string)body["fingerprint"], fingerprintText, StringComparison.Ordinal) ||
          !Guid.TryParseExact((string)body["deviceId"], "D", out _))
        throw new InvalidOperationException("Client certificate fingerprint mismatch.");
      string displayName = (string)body["displayName"];
      string platform = (string)body["platform"];
      if (String.IsNullOrWhiteSpace(displayName) || displayName.Length > 64 ||
          (platform != "android" && platform != "windows"))
        throw new InvalidOperationException("Invalid client identity metadata.");
      if (!VerifyClientProof(certificateDer, nonce, GetFingerprint(serverCertificateDer), signature))
        throw new InvalidOperationException("Client proof of possession is invalid.");

      return new PairBeginPeer(certificateDer, fingerprintText, (string)body["deviceId"], displayName, platform);
    }

    public static ServerHelloData ValidateServerHello(
      IDictionary<string, object> message, byte[] tlsCertificateDer) {
      if (message == null || !message.ContainsKey("v") || Convert.ToInt32(message["v"]) != 1 ||
          !message.ContainsKey("type") || !Object.Equals(message["type"], "hello") ||
          !message.ContainsKey("body") || !(message["body"] is IDictionary<string, object>))
        throw new InvalidOperationException("Invalid Fylink server hello.");
      var body = (IDictionary<string, object>)message["body"];
      try {
        int min = Convert.ToInt32(body["protocolMin"]);
        int max = Convert.ToInt32(body["protocolMax"]);
        int port = Convert.ToInt32(body["tcpPort"]);
        byte[] nonce = Convert.FromBase64String((string)body["nonce"]);
        byte[] certificate = Convert.FromBase64String((string)body["certificateDer"]);
        string deviceId = (string)body["deviceId"];
        string displayName = (string)body["displayName"];
        string platform = (string)body["platform"];
        if (min > 1 || max < 1 || port < 1 || port > 65535 || nonce.Length != 32 ||
            certificate.Length == 0 || certificate.Length > 64 * 1024 ||
            String.IsNullOrWhiteSpace(displayName) || displayName.Length > 64 ||
            (platform != "android" && platform != "windows") ||
            !TlsCertificateMatchesHello(tlsCertificateDer, certificate))
          throw new InvalidOperationException("Invalid or mismatched Fylink server hello.");
        string fingerprint = "sha256:" + BitConverter.ToString(GetFingerprint(certificate)).Replace("-", "").ToLowerInvariant();
        if (!Guid.TryParseExact(deviceId, "D", out _))
          throw new InvalidOperationException("Server identity fingerprint mismatch.");
        return new ServerHelloData(nonce, certificate, fingerprint, deviceId, displayName, platform, port);
      } catch (KeyNotFoundException) {
        throw new InvalidOperationException("Incomplete Fylink server hello.");
      } catch (FormatException) {
        throw new InvalidOperationException("Invalid base64 in Fylink server hello.");
      } catch (InvalidCastException) {
        throw new InvalidOperationException("Invalid field type in Fylink server hello.");
      }
    }

    public static byte[] GetFingerprint(byte[] certificateDer) {
      if (certificateDer == null || certificateDer.Length == 0)
        throw new ArgumentException("Certificate is required.", nameof(certificateDer));
      using (var sha = SHA256.Create()) return sha.ComputeHash(certificateDer);
    }
  }

  public sealed class PairBeginPeer {
    public byte[] CertificateDer { get; private set; }
    public string DeviceId { get; private set; }
    public string Fingerprint { get; private set; }
    public string DeviceId { get; private set; }
    public string DisplayName { get; private set; }
    public string Platform { get; private set; }
    public PairBeginPeer(byte[] certificate, string fingerprint, string deviceId, string displayName, string platform) {
      CertificateDer = certificate; Fingerprint = fingerprint; DeviceId = deviceId;
      DisplayName = displayName; Platform = platform;
    }
  }

  public sealed class ServerHelloData {
    public byte[] Nonce { get; private set; }
    public byte[] CertificateDer { get; private set; }
    public string Fingerprint { get; private set; }
    public string DeviceId { get; private set; }
    public string DisplayName { get; private set; }
    public string Platform { get; private set; }
    public int TcpPort { get; private set; }
    public ServerHelloData(byte[] nonce, byte[] certificate, string fingerprint, string deviceId, string name, string platform, int port) {
      Nonce = nonce; CertificateDer = certificate; Fingerprint = fingerprint; DeviceId = deviceId;
      DisplayName = name; Platform = platform; TcpPort = port;
    }
  }
}
