using System;
using System.Security.Cryptography;
using System.Text;

namespace Fylink.Windows.Security {
  /// <summary>Byte-exact Fylink v1 six-digit short authentication string.</summary>
  public static class PairingSas {
    public static string Calculate(byte[] localFingerprint, byte[] remoteFingerprint, byte[] nonce) {
      if (localFingerprint == null || localFingerprint.Length != 32)
        throw new ArgumentException("Fingerprint must be 32 bytes.", nameof(localFingerprint));
      if (remoteFingerprint == null || remoteFingerprint.Length != 32)
        throw new ArgumentException("Fingerprint must be 32 bytes.", nameof(remoteFingerprint));
      if (nonce == null || nonce.Length != 32)
        throw new ArgumentException("Nonce must be 32 bytes.", nameof(nonce));

      byte[] lower, upper;
      if (Compare(localFingerprint, remoteFingerprint) <= 0) {
        lower = localFingerprint; upper = remoteFingerprint;
      } else {
        lower = remoteFingerprint; upper = localFingerprint;
      }

      byte[] prefix = Encoding.UTF8.GetBytes("FYLINK-SAS-V1");
      byte[] input = new byte[prefix.Length + 96];
      Buffer.BlockCopy(prefix, 0, input, 0, prefix.Length);
      Buffer.BlockCopy(lower, 0, input, prefix.Length, 32);
      Buffer.BlockCopy(upper, 0, input, prefix.Length + 32, 32);
      Buffer.BlockCopy(nonce, 0, input, prefix.Length + 64, 32);
      using (SHA256 sha = SHA256.Create()) {
        byte[] digest = sha.ComputeHash(input);
        uint first = ((uint)digest[0] << 24) | ((uint)digest[1] << 16) |
          ((uint)digest[2] << 8) | digest[3];
        return (first % 1000000u).ToString("D6", System.Globalization.CultureInfo.InvariantCulture);
      }
    }

    private static int Compare(byte[] a, byte[] b) {
      for (int i = 0; i < 32; i++) if (a[i] != b[i]) return a[i] < b[i] ? -1 : 1;
      return 0;
    }
  }
}
