using System;
using System.IO;
using System.Net;
using System.Net.Security;
using System.Net.Sockets;
using System.Security.Authentication;
using System.Security.Cryptography.X509Certificates;
using System.Threading;
using System.Threading.Tasks;
using Fylink.Windows.Security;

namespace Fylink.Windows.Networking {
  /// <summary>
  /// TLS 1.2 TCP transport. The pairing layer supplies certificate validation;
  /// unknown certificates must not be accepted without an explicit SAS flow.
  /// </summary>
  public sealed class FylinkTlsTransport : IDisposable {
    public const int DefaultPort = 43821;
    private readonly TcpListener listener;
    private readonly DeviceIdentity identity;
    private bool disposed;

    public FylinkTlsTransport(DeviceIdentity identity, IPAddress bindAddress = null, int port = DefaultPort) {
      this.identity = identity ?? throw new ArgumentNullException(nameof(identity));
      listener = new TcpListener(bindAddress ?? IPAddress.Any, port);
    }

    public void Start(int backlog = 16) {
      ThrowIfDisposed();
      listener.Start(backlog);
    }

    public async Task<SslStream> AcceptAsync(CancellationToken cancellationToken) {
      ThrowIfDisposed();
      TcpClient client = await listener.AcceptTcpClientAsync().ConfigureAwait(false);
      try {
        using (var timeout = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken)) {
          timeout.CancelAfter(TimeSpan.FromSeconds(15));
          using (timeout.Token.Register(() => client.Close())) {
            var ssl = new SslStream(client.GetStream(), false);
            await ssl.AuthenticateAsServerAsync(identity.Certificate, false,
              SslProtocols.Tls12, false).ConfigureAwait(false);
            return ssl;
          }
        }
      } catch {
        client.Close();
        throw;
      }
    }

    public static async Task<SslStream> ConnectAsync(
      string host, int port,
      RemoteCertificateValidationCallback validatePeer,
      CancellationToken cancellationToken) {
      if (String.IsNullOrWhiteSpace(host)) throw new ArgumentException("Host is required.", nameof(host));
      if (validatePeer == null) throw new ArgumentNullException(nameof(validatePeer));
      var client = new TcpClient();
      try {
        using (var timeout = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken)) {
          timeout.CancelAfter(TimeSpan.FromSeconds(10));
          using (timeout.Token.Register(() => client.Close())) {
            await client.ConnectAsync(host, port).ConfigureAwait(false);
            var ssl = new SslStream(client.GetStream(), false, validatePeer);
            await ssl.AuthenticateAsClientAsync(host, null, SslProtocols.Tls12, false).ConfigureAwait(false);
            return ssl;
          }
        }
      } catch {
        client.Close();
        throw;
      }
    }

    private void ThrowIfDisposed() {
      if (disposed) throw new ObjectDisposedException(nameof(FylinkTlsTransport));
    }

    public void Dispose() {
      if (disposed) return;
      disposed = true;
      listener.Stop();
    }
  }
}
