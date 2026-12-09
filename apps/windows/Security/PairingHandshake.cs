using System;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;

namespace Fylink.Windows.Security {
  /// <summary>
  /// v1 application pairing primitives. TLS authenticates the server; this
  /// layer binds hello to the TLS certificate and verifies client key proof.
  /// </summary>
  public static class PairingHandshake {
    private static readonly byte[] Domain = Encoding.UTF8.GetBytes("FYLINK-PAIR-V1");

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

    /// <summary>Verify pair_begin proof against the DER certificate supplied by the peer.</summary>
    public static bool VerifyClientProof(
      byte[] clientCertificateDer, byte[] nonce, byte[] serverFingerprint, byte[] signature) {
      if (clientCertificateDer == null || clientCertificateDer.Length == 0 ||
          signature == null || signature.Length == 0) return false;
      try {
        using (var certificate = new X509Certificate2(clientCertificateDer)) {
          if (DateTime.UtcNow < certificate.NotBefore.ToUniversalTime() ||
              DateTime.UtcNow > certificate.NotAfter.ToUniversalTime()) return false;
          using (RSA publicKey = certificate.GetRSAPublicKey()) {
            if (publicKey == null || publicKey.KeySize < 2048) return false;
            return publicKey.VerifyData(
              CreateChallenge(nonce, serverFingerprint),
              signature,
              HashAlgorithmName.SHA256,
              RSASignaturePadding.Pkcs1);
          }
        }
      } catch (CryptographicException) {
        return false;
      } catch (ArgumentException) {
        return false;
      }
    }

    public static byte[] GetFingerprint(byte[] certificateDer) {
      if (certificateDer == null || certificateDer.Length == 0)
        throw new ArgumentException("Certificate is required.", nameof(certificateDer));
      using (var sha = SHA256.Create()) return sha.ComputeHash(certificateDer);
    }
  }
}
