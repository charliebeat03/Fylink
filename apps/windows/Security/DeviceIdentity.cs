using System;
using System.IO;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;

namespace Fylink.Windows.Security {
  /// <summary>Persistent per-installation TLS identity protected with Windows DPAPI.</summary>
  public sealed class DeviceIdentity : IDisposable {
    private const string FileName = "identity.dat";
    public X509Certificate2 Certificate { get; private set; }

    private DeviceIdentity(X509Certificate2 certificate) { Certificate = certificate; }

    public static DeviceIdentity LoadOrCreate() {
      string folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Fylink");
      Directory.CreateDirectory(folder);
      string path = Path.Combine(folder, FileName);

      if (File.Exists(path)) {
        try {
          byte[] protectedBytes = File.ReadAllBytes(path);
          byte[] pfx = ProtectedData.Unprotect(protectedBytes, null, DataProtectionScope.CurrentUser);
          return new DeviceIdentity(new X509Certificate2(pfx, String.Empty,
            X509KeyStorageFlags.Exportable | X509KeyStorageFlags.PersistKeySet));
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
            X509KeyStorageFlags.Exportable | X509KeyStorageFlags.PersistKeySet));
        }
      }
    }

    public string GetSha256Fingerprint() {
      using (var sha = SHA256.Create()) {
        byte[] hash = sha.ComputeHash(Certificate.RawData);
        return "sha256:" + BitConverter.ToString(hash).Replace("-", "").ToLowerInvariant();
      }
    }

    public void Dispose() {
      if (Certificate != null) { Certificate.Dispose(); Certificate = null; }
    }
  }
}
