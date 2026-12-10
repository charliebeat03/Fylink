using System;
using System.IO;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;

namespace Fylink.Windows.Security {
  /// <summary>Persistent per-installation TLS identity protected with Windows DPAPI.</summary>
  public sealed class DeviceIdentity : IDisposable {
    private const string FileName = "identity.dat";
    public X509Certificate2 Certificate { get; private set; }
    public string DeviceId { get; private set; }

    private DeviceIdentity(X509Certificate2 certificate, string deviceId) { Certificate = certificate; DeviceId = deviceId; }

    public static DeviceIdentity LoadOrCreate() {
      string folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Fylink");
      Directory.CreateDirectory(folder);
      string path = Path.Combine(folder, FileName);

      if (File.Exists(path)) {
        try {
          byte[] protectedBytes = File.ReadAllBytes(path);
          byte[] pfx = ProtectedData.Unprotect(protectedBytes, null, DataProtectionScope.CurrentUser);
          return new DeviceIdentity(new X509Certificate2(pfx, String.Empty,
            X509KeyStorageFlags.Exportable | X509KeyStorageFlags.PersistKeySet), LoadOrCreateDeviceId(folder));
        } catch (CryptographicException) {
          // Corrupt or inaccessible identity: do not silently reuse invalid key material.
          throw new InvalidDataException("The saved Fylink identity cannot be opened. Remove the local identity file to create a new pairing identity.");
        }
      }

      using (RSA rsa = RSA.Create()) {
        rsa.KeySize = 2048;
        var request = new CertificateRequest(
          new X500DistinguishedName("CN=Fylink Local Device"),
          rsa,
          HashAlgorithmName.SHA256,
          RSASignaturePadding.Pkcs1);
        request.CertificateExtensions.Add(new X509BasicConstraintsExtension(false, false, 0, false));
        request.CertificateExtensions.Add(new X509KeyUsageExtension(
          X509KeyUsageFlags.DigitalSignature | X509KeyUsageFlags.KeyEncipherment, false));
        using (X509Certificate2 generated = request.CreateSelfSigned(
          DateTimeOffset.UtcNow.AddMinutes(-5), DateTimeOffset.UtcNow.AddYears(10))) {
          byte[] pfx = generated.Export(X509ContentType.Pfx, String.Empty);
          byte[] protectedBytes = ProtectedData.Protect(pfx, null, DataProtectionScope.CurrentUser);
          File.WriteAllBytes(path, protectedBytes);
          return new DeviceIdentity(new X509Certificate2(pfx, String.Empty,
            X509KeyStorageFlags.Exportable | X509KeyStorageFlags.PersistKeySet), LoadOrCreateDeviceId(folder));
        }
      }
    }

    private static string LoadOrCreateDeviceId(string folder) {
      string path = Path.Combine(folder, "device-id.dat");
      if (File.Exists(path)) {
        try {
          string saved = Encoding.UTF8.GetString(ProtectedData.Unprotect(File.ReadAllBytes(path), null, DataProtectionScope.CurrentUser));
          Guid parsed;
          if (!Guid.TryParseExact(saved, "D", out parsed)) throw new InvalidDataException("Invalid saved Fylink device ID.");
          return parsed.ToString("D").ToLowerInvariant();
        } catch (CryptographicException) { throw new InvalidDataException("The saved Fylink device ID cannot be opened."); }
      }
      string created = Guid.NewGuid().ToString("D").ToLowerInvariant();
      File.WriteAllBytes(path, ProtectedData.Protect(Encoding.UTF8.GetBytes(created), null, DataProtectionScope.CurrentUser));
      return created;
    }

    public string GetSha256Fingerprint() {
      using (var sha = SHA256.Create()) {
        byte[] hash = sha.ComputeHash(Certificate.RawData);
        return "sha256:" + BitConverter.ToString(hash).Replace("-", "").ToLowerInvariant();
      }
    }

    public byte[] GetFingerprintBytes() {
      using (var sha = SHA256.Create()) return sha.ComputeHash(Certificate.RawData);
    }

    public byte[] SignPairingChallenge(byte[] nonce, byte[] serverFingerprint) {
      if (nonce == null || nonce.Length != 32) throw new ArgumentException("Nonce must contain 32 bytes.", nameof(nonce));
      if (serverFingerprint == null || serverFingerprint.Length != 32) throw new ArgumentException("Fingerprint must contain 32 bytes.", nameof(serverFingerprint));
      byte[] prefix = Encoding.UTF8.GetBytes("FYLINK-PAIR-V1");
      byte[] input = new byte[prefix.Length + nonce.Length + serverFingerprint.Length];
      Buffer.BlockCopy(prefix, 0, input, 0, prefix.Length);
      Buffer.BlockCopy(nonce, 0, input, prefix.Length, nonce.Length);
      Buffer.BlockCopy(serverFingerprint, 0, input, prefix.Length + nonce.Length, serverFingerprint.Length);
      using (RSA rsa = Certificate.GetRSAPrivateKey()) {
        return rsa.SignData(input, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
      }
    }

    public void Dispose() {
      if (Certificate != null) { Certificate.Dispose(); Certificate = null; }
    }
  }
}
