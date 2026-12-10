using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace Fylink.Windows.Security {
  /// <summary>Public peer identity pins protected at rest with Windows DPAPI.</summary>
  public sealed class PeerPinRecord {
    public string DeviceId { get; set; }
    public string DisplayName { get; set; }
    public string Platform { get; set; }
    public string Fingerprint { get; set; }
    public string PairedAt { get; set; }
  }

  public sealed class PeerPinStore {
    private static readonly Regex DeviceIdPattern = new Regex(@"^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$", RegexOptions.Compiled);
    private static readonly Regex FingerprintPattern =
      new Regex(@"^sha256:[0-9a-f]{64}$", RegexOptions.Compiled);
    private readonly string path;
    private readonly JavaScriptSerializer serializer =
      new JavaScriptSerializer { MaxJsonLength = 1024 * 1024, RecursionLimit = 16 };

    public PeerPinStore() {
      string folder = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Fylink");
      Directory.CreateDirectory(folder);
      path = Path.Combine(folder, "peer-pins.dat");
    }

    public IList<PeerPinRecord> List() {
      if (!File.Exists(path)) return new List<PeerPinRecord>();
      try {
        byte[] protectedBytes = File.ReadAllBytes(path);
        byte[] clear = ProtectedData.Unprotect(protectedBytes, null, DataProtectionScope.CurrentUser);
        var records = serializer.Deserialize<List<PeerPinRecord>>(System.Text.Encoding.UTF8.GetString(clear));
        if (records == null) throw new InvalidDataException("Peer pin store is empty or invalid.");
        foreach (var record in records) Validate(record);
        return records;
      } catch (CryptographicException) {
        throw new InvalidDataException("The saved Fylink peer store cannot be opened.");
      }
    }

    public bool ContainsFingerprint(string fingerprint) {
      return List().Any(p => String.Equals(p.Fingerprint, fingerprint, StringComparison.Ordinal));
    }

    public PeerPinRecord FindByDeviceId(string deviceId) {
      return List().FirstOrDefault(p => String.Equals(p.DeviceId, deviceId, StringComparison.Ordinal));
    }

    public void EnsureFingerprintUnchanged(string deviceId, string fingerprint) {
      PeerPinRecord previous = FindByDeviceId(deviceId);
      if (previous != null && !String.Equals(previous.Fingerprint, fingerprint, StringComparison.Ordinal))
        throw new InvalidOperationException("Known Fylink device presented a changed certificate.");
    }

    /// <summary>Call only after the local user confirms the matching SAS.</summary>
    public void SaveApprovedPeer(PeerPinRecord peer) {
      Validate(peer);
      var records = List()
        .Where(p => !String.Equals(p.Fingerprint, peer.Fingerprint, StringComparison.Ordinal) &&
                    !String.Equals(p.DeviceId, peer.DeviceId, StringComparison.Ordinal))
        .ToList();
      records.Add(peer);
      Write(records);
    }

    public void RevokeFingerprint(string fingerprint) {
      Write(List().Where(p => !String.Equals(p.Fingerprint, fingerprint, StringComparison.Ordinal)).ToList());
    }

    private void Write(IList<PeerPinRecord> records) {
      byte[] clear = System.Text.Encoding.UTF8.GetBytes(serializer.Serialize(records));
      byte[] protectedBytes = ProtectedData.Protect(clear, null, DataProtectionScope.CurrentUser);
      string temporary = path + ".tmp";
      File.WriteAllBytes(temporary, protectedBytes);
      if (File.Exists(path)) {
        string backup = path + ".bak";
        if (File.Exists(backup)) File.Delete(backup);
        File.Replace(temporary, path, backup, true);
        if (File.Exists(backup)) File.Delete(backup);
      } else {
        File.Move(temporary, path);
      }
    }

    private static void Validate(PeerPinRecord peer) {
      if (peer == null || !DeviceIdPattern.IsMatch(peer.DeviceId ?? String.Empty) ||
          String.IsNullOrWhiteSpace(peer.DisplayName) ||
          (peer.Platform != "android" && peer.Platform != "windows") ||
          !FingerprintPattern.IsMatch(peer.Fingerprint ?? String.Empty))
        throw new InvalidDataException("Invalid Fylink peer pin.");
      DateTime parsed;
      if (!DateTime.TryParse(peer.PairedAt, null, System.Globalization.DateTimeStyles.RoundtripKind, out parsed))
        throw new InvalidDataException("Invalid Fylink peer pin date.");
    }
  }
}
