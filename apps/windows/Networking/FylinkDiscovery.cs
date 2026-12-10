using System;
using System.Collections.Generic;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Text.RegularExpressions;

namespace Fylink.Windows.Networking {
  /// <summary>Untrusted UDP broadcast discovery. It never authenticates peers.</summary>
  public sealed class FylinkDiscovery : IDisposable {
    public const int DiscoveryPort = 43822;
    public const int MaxDatagramBytes = 1200;
    private static readonly Regex DeviceIdPattern = new Regex(@"^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$", RegexOptions.Compiled);
    private static readonly byte[] Magic = Encoding.ASCII.GetBytes("FYLINK1\n");
    private readonly UdpClient client;
    private readonly string deviceId;
    private readonly string displayName;
    private readonly int tcpPort;
    private bool disposed;

    public FylinkDiscovery(string deviceId, string displayName, int tcpPort) {
      if (!DeviceIdPattern.IsMatch(deviceId ?? String.Empty)) throw new ArgumentException("Device ID must be a persistent UUID.", nameof(deviceId));
      if (String.IsNullOrWhiteSpace(displayName) || displayName.Length > 64) throw new ArgumentException("Display name must contain 1..64 characters.", nameof(displayName));
      if (tcpPort < 1 || tcpPort > 65535) throw new ArgumentOutOfRangeException(nameof(tcpPort));
      this.deviceId = deviceId;
      this.displayName = displayName.Trim();
      this.tcpPort = tcpPort;
      client = new UdpClient(AddressFamily.InterNetwork);
      client.EnableBroadcast = true;
      client.Client.SetSocketOption(SocketOptionLevel.Socket, SocketOptionName.ReuseAddress, true);
      client.Client.Bind(new IPEndPoint(IPAddress.Any, DiscoveryPort));
    }

    public byte[] CreateAnnouncement() {
      var body = new Dictionary<string, object> {
        { "deviceId", deviceId }, { "displayName", displayName }, { "platform", "windows" },
        { "tcpPort", tcpPort }, { "protocolMin", 1 }, { "protocolMax", 1 },
        { "nonce", Guid.NewGuid().ToString("N") }
      };
      string json = new JavaScriptSerializer().Serialize(body);
      byte[] payload = Encoding.UTF8.GetBytes(json);
      byte[] result = new byte[Magic.Length + payload.Length];
      Buffer.BlockCopy(Magic, 0, result, 0, Magic.Length);
      Buffer.BlockCopy(payload, 0, result, Magic.Length, payload.Length);
      if (result.Length > MaxDatagramBytes) throw new InvalidOperationException("Discovery datagram exceeds 1200 bytes.");
      return result;
    }

    public Task<int> AnnounceAsync() {
      ThrowIfDisposed();
      byte[] payload = CreateAnnouncement();
      return client.SendAsync(payload, payload.Length, new IPEndPoint(IPAddress.Broadcast, DiscoveryPort));
    }

    public async Task<FylinkDiscoveredDevice> ReceiveAsync(CancellationToken cancellationToken) {
      ThrowIfDisposed();
      using (cancellationToken.Register(() => { try { client.Close(); } catch { } })) {
        while (!cancellationToken.IsCancellationRequested) {
          UdpReceiveResult result;
          try { result = await client.ReceiveAsync().ConfigureAwait(false); }
          catch (ObjectDisposedException) { cancellationToken.ThrowIfCancellationRequested(); throw; }
          if (result.Buffer.Length > MaxDatagramBytes || result.Buffer.Length <= Magic.Length) continue;
          bool matches = true;
          for (int i = 0; i < Magic.Length; i++) if (result.Buffer[i] != Magic[i]) { matches = false; break; }
          if (!matches) continue;
          try {
            string json = new UTF8Encoding(false, true).GetString(result.Buffer, Magic.Length, result.Buffer.Length - Magic.Length);
            var serializer = new JavaScriptSerializer { MaxJsonLength = MaxDatagramBytes, RecursionLimit = 8 };
            var map = serializer.DeserializeObject(json) as Dictionary<string, object>;
            if (map == null || !map.ContainsKey("deviceId") || !map.ContainsKey("displayName") ||
                !map.ContainsKey("platform") || !map.ContainsKey("tcpPort") ||
                !map.ContainsKey("protocolMin") || !map.ContainsKey("protocolMax") || !map.ContainsKey("nonce")) continue;
            string id = map["deviceId"] as string, name = map["displayName"] as string, platform = map["platform"] as string;
            int port = Convert.ToInt32(map["tcpPort"]), min = Convert.ToInt32(map["protocolMin"]), max = Convert.ToInt32(map["protocolMax"]);
            if (!DeviceIdPattern.IsMatch(id ?? String.Empty) || String.IsNullOrWhiteSpace(name) || name.Length > 64 || (platform != "android" && platform != "windows") ||
                port < 1 || port > 65535 || min > 1 || max < 1 || String.IsNullOrWhiteSpace(map["nonce"] as string) ||
                id == deviceId) continue;
            return new FylinkDiscoveredDevice(id, name, platform, result.RemoteEndPoint.Address, port);
          } catch (Exception ex) when (ex is ArgumentException || ex is InvalidOperationException || ex is FormatException || ex is InvalidCastException) {
            // Ignore malformed and unauthenticated discovery packets.
          }
        }
      }
      cancellationToken.ThrowIfCancellationRequested();
      throw new OperationCanceledException();
    }

    private void ThrowIfDisposed() { if (disposed) throw new ObjectDisposedException(nameof(FylinkDiscovery)); }
    public void Dispose() { if (disposed) return; disposed = true; client.Close(); }
  }

  public sealed class FylinkDiscoveredDevice {
    public string DeviceId { get; private set; }
    public string DisplayName { get; private set; }
    public string Platform { get; private set; }
    public IPAddress Address { get; private set; }
    public int TcpPort { get; private set; }
    public FylinkDiscoveredDevice(string id, string name, string platform, IPAddress address, int port) {
      DeviceId = id; DisplayName = name; Platform = platform; Address = address; TcpPort = port;
    }
  }
}
