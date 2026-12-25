using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.Linq;
using Microsoft.Win32;
using System.Net.Security;
using System.Net.Sockets;
using System.Security.Authentication;
using System.Security.Cryptography.X509Certificates;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Threading;
using Fylink.Windows.Networking;
using Fylink.Windows.Security;

namespace Fylink.Windows {
  public partial class MainWindow : Window {
    private readonly DeviceIdentity identity;
    private readonly PeerPinStore pins = new PeerPinStore();
    private readonly ObservableCollection<FylinkDiscoveredDevice> devices = new ObservableCollection<FylinkDiscoveredDevice>();
    private readonly Dictionary<string, DateTime> lastSeen = new Dictionary<string, DateTime>(StringComparer.Ordinal);
    private readonly List<ActiveSession> sessions = new List<ActiveSession>();
    private bool transferBusy;
    private FylinkTlsTransport transport;
    private FylinkDiscovery discovery;
    private PairingSessionCoordinator pairing;
    private CancellationTokenSource lifetime;
    private DispatcherTimer announceTimer;
    private DispatcherTimer pruneTimer;
    private bool running;
    private bool closing;

    public MainWindow() {
      InitializeComponent();
      identity = ((App)Application.Current).Identity;
      pairing = new PairingSessionCoordinator(identity, pins, Environment.MachineName, "windows");
      DevicesList.ItemsSource = devices;
    }

    private async void SearchButton_Click(object sender, RoutedEventArgs e) {
      if (running) { StopNetwork(); return; }
      SearchButton.IsEnabled = false;
      try {
        transport = new FylinkTlsTransport(identity);
        transport.Start();
        discovery = new FylinkDiscovery(identity.DeviceId, Environment.MachineName, FylinkTlsTransport.DefaultPort);
        lifetime = new CancellationTokenSource();
        running = true;
        SearchButton.Content = "Detener búsqueda";
        StatusText.Text = "Buscando dispositivos en la red local…";
        announceTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(2) };
        announceTimer.Tick += async (_, __) => await AnnounceAsync();
        announceTimer.Start();
        pruneTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(3) };
        pruneTimer.Tick += (_, __) => PruneDevices();
        pruneTimer.Start();
        await AnnounceAsync();
        _ = ReceiveLoop(lifetime.Token);
        _ = AcceptLoop(lifetime.Token);
      } catch (Exception ex) {
        StopNetwork();
        StatusText.Text = "No se pudo iniciar la red local.";
        MessageBox.Show(this, ex.Message, "Fylink", MessageBoxButton.OK, MessageBoxImage.Warning);
      } finally {
        SearchButton.IsEnabled = true;
      }
    }

    private async Task AnnounceAsync() {
      if (!running || discovery == null) return;
      try { await discovery.AnnounceAsync(); }
      catch (Exception ex) when (running) { StatusText.Text = "Error anunciando el dispositivo: " + ex.Message; }
    }

    private async Task ReceiveLoop(CancellationToken token) {
      while (!token.IsCancellationRequested) {
        try {
          FylinkDiscoveredDevice device = await discovery.ReceiveAsync(token).ConfigureAwait(false);
          await Dispatcher.InvokeAsync(() => {
            lastSeen[device.DeviceId] = DateTime.UtcNow;
            int index = devices.IndexOf(devices.FirstOrDefault(x => x.DeviceId == device.DeviceId));
            if (index >= 0) devices[index] = device;
            else devices.Add(device);
          });
        } catch (OperationCanceledException) { break; }
        catch (ObjectDisposedException) { break; }
        catch (Exception ex) {
          if (token.IsCancellationRequested) break;
          await Dispatcher.InvokeAsync(() => StatusText.Text = "Error de descubrimiento: " + ex.Message);
        }
      }
    }

    private async Task AcceptLoop(CancellationToken token) {
      while (!token.IsCancellationRequested) {
        try {
          SslStream stream = await transport.AcceptAsync(token).ConfigureAwait(false);
          _ = HandleIncoming(stream, token);
        } catch (Exception ex) {
          if (token.IsCancellationRequested) break;
          await Dispatcher.InvokeAsync(() => StatusText.Text = ex is AuthenticationException ? "Un equipo alcanzó Fylink, pero falló la negociación TLS. Revisa que ambas versiones estén actualizadas." : "Error aceptando conexión: " + ex.Message);
        }
      }
    }

    private async Task HandleIncoming(SslStream stream, CancellationToken token) {
      try {
        PairingSessionGate gate = await pairing.HostAsync(stream, FylinkTlsTransport.DefaultPort,
          (peer, sas, known) => AskConsentAsync(peer, sas, known), token).ConfigureAwait(false);
        await Dispatcher.InvokeAsync(() => {
          AddSession(stream, gate, "Dispositivo entrante");
          StatusText.Text = "Conexión segura establecida con un dispositivo.";
        });
      } catch (Exception ex) {
        try { stream.Dispose(); } catch { }
        if (!token.IsCancellationRequested)
          await Dispatcher.InvokeAsync(() => StatusText.Text = "Emparejamiento entrante rechazado o fallido: " + ex.Message);
      }
    }

    private async void ConnectSelected_Click(object sender, RoutedEventArgs e) {
      var device = DevicesList.SelectedItem as FylinkDiscoveredDevice;
      if (device == null) {
        MessageBox.Show(this, "Selecciona primero un dispositivo de la lista.", "Fylink", MessageBoxButton.OK, MessageBoxImage.Information);
        return;
      }
      await ConnectToAsync(device.Address.ToString(), device.TcpPort, device.DisplayName);
    }

    private async void ConnectManual_Click(object sender, RoutedEventArgs e) {
      int port;
      if (String.IsNullOrWhiteSpace(HostTextBox.Text) || !Int32.TryParse(PortTextBox.Text, out port) || port < 1 || port > 65535) {
        MessageBox.Show(this, "Introduce una dirección IP o nombre de equipo y un puerto válido.", "Fylink", MessageBoxButton.OK, MessageBoxImage.Warning);
        return;
      }
      await ConnectToAsync(HostTextBox.Text.Trim(), port, HostTextBox.Text.Trim());
    }

    private async Task ConnectToAsync(string host, int port, string label) {
      if (!running || lifetime == null) {
        MessageBox.Show(this, "Inicia primero la búsqueda para activar el listener local.", "Fylink", MessageBoxButton.OK, MessageBoxImage.Information);
        return;
      }
      StatusText.Text = "Conectando con " + label + "…";
      byte[] peerCertificateDer = null;
      SslStream stream = null;
      string connectionStage = "TCP/TLS";
      try {
        RemoteCertificateValidationCallback validate = (sender, certificate, chain, errors) => {
          if (certificate == null) return false;
          using (var copy = new X509Certificate2(certificate)) peerCertificateDer = copy.RawData;
          return true; // Provisional only; hello/pair_begin/SAS validate this certificate below.
        };
        stream = await FylinkTlsTransport.ConnectAsync(host, port, validate, lifetime.Token);
        if (peerCertificateDer == null) throw new InvalidOperationException("El certificado TLS remoto no está disponible.");
        connectionStage = "emparejamiento";
        PairingSessionGate gate = await pairing.JoinAsync(stream, peerCertificateDer, (peer, sas, known) => AskConsentAsync(peer, sas, known), lifetime.Token);
        AddSession(stream, gate, label);
        StatusText.Text = "Conexión segura establecida con " + label + ".";
      } catch (Exception ex) {
        if (stream != null) stream.Dispose();
        StatusText.Text = "No se pudo conectar con " + label + ".";
        MessageBox.Show(this, "Etapa: " + connectionStage + Environment.NewLine + Environment.NewLine + ex.GetType().Name + ": " + ex.Message + Environment.NewLine + Environment.NewLine + ConnectionTroubleshooting(ex),
          "Fylink · Diagnóstico", MessageBoxButton.OK, MessageBoxImage.Warning);
      }
    }

    private static string ConnectionTroubleshooting(Exception error) {
      if (error is SocketException)
        return "El equipo fue descubierto, pero no se pudo abrir TCP. Comprueba que Windows Firewall permita Fylink en redes privadas y que TCP 43821 esté disponible. Desactiva VPN o aislamiento de clientes del hotspot.";
      if (error is AuthenticationException)
        return "El socket se abrió, pero no se completó TLS. Cierra y vuelve a abrir Fylink en ambos equipos y comprueba que usan la misma versión.";
      if (error is TimeoutException || error is OperationCanceledException)
        return "La operación agotó el tiempo de espera. Comprueba la señal Wi-Fi, el hotspot y que ambos equipos sigan en la misma red.";
      return "Si el otro equipo aparece en la lista, el descubrimiento UDP funciona. La conexión usa TCP 43821 y el descubrimiento UDP 43822. Revisa el Firewall de Windows para redes privadas.";
    }

    private void AddSession(System.IO.Stream stream, PairingSessionGate gate, string name) {
      var session = new ActiveSession(name, stream, gate);
      sessions.Add(session);
      SessionsList.Items.Add(session);
      SessionsList.SelectedItem = session;
      SessionText.Text = sessions.Count + " conexiones seguras";
      SendButton.IsEnabled = true;
      ReceiveButton.IsEnabled = true;
    }

    private async void SendButton_Click(object sender, RoutedEventArgs e) {
      var session = SessionsList.SelectedItem as ActiveSession;
      if (session == null || transferBusy) return;
      var picker = new OpenFileDialog { Title = "Selecciona los archivos que deseas enviar", Multiselect = false, CheckFileExists = true };
      if (picker.ShowDialog(this) != true) return;
      SetTransferBusy(true, "Preparando archivos…");
      try {
        foreach (string path in picker.FileNames) {
          var info = new System.IO.FileInfo(path);
          var outcome = await session.Transfer.SendFileAsync(path, (sent, total) => Dispatcher.InvokeAsync(() => {
            TransferProgressBar.Visibility = Visibility.Visible;
            TransferProgressBar.Value = total == 0 ? 100 : sent * 100.0 / total;
            TransferStatusText.Text = "Enviando " + info.Name + " · " + FormatBytes(sent) + " / " + FormatBytes(total);
          }), lifetime != null ? lifetime.Token : CancellationToken.None);
          if (outcome.Status != "completed") throw new InvalidOperationException("La transferencia terminó con estado: " + outcome.Status);
        }
        TransferStatusText.Text = "Envío completado correctamente.";
        TransferProgressBar.Value = 100;
      } catch (Exception ex) {
        TransferStatusText.Text = "Error al enviar: " + ex.Message;
        MessageBox.Show(this, ex.Message, "Fylink", MessageBoxButton.OK, MessageBoxImage.Warning);
      } finally { SetTransferBusy(false, TransferStatusText.Text); }
    }

    private async void ReceiveButton_Click(object sender, RoutedEventArgs e) {
      var session = SessionsList.SelectedItem as ActiveSession;
      if (session == null || transferBusy) return;
      string destination = null;
      Func<TransferOffer, Task<bool>> approve = offer => Dispatcher.InvokeAsync(() => {
        string details = "Archivo: " + offer.FileName + "\\nTamaño: " + FormatBytes(offer.Size) + "\\nTipo: " + offer.MimeType + "\\n\\n¿Deseas recibirlo?";
        if (MessageBox.Show(this, details, "Archivo entrante", MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes) return false;
        using (var folder = new System.Windows.Forms.FolderBrowserDialog { Description = "Selecciona dónde guardar " + offer.FileName, ShowNewFolderButton = true }) {
          if (folder.ShowDialog() != System.Windows.Forms.DialogResult.OK) return false;
          destination = folder.SelectedPath;
          return true;
        }
      }).Task;
      SetTransferBusy(true, "Esperando un archivo entrante…");
      try {
        var outcome = await session.Transfer.ReceiveFileAsync(
          Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments),
          approve,
          (received, total) => Dispatcher.InvokeAsync(() => {
            TransferProgressBar.Visibility = Visibility.Visible;
            TransferProgressBar.Value = total == 0 ? 100 : received * 100.0 / total;
            TransferStatusText.Text = "Recibiendo · " + FormatBytes(received) + " / " + FormatBytes(total);
          }),
          lifetime != null ? lifetime.Token : CancellationToken.None,
          offer => Task.FromResult(destination));
        if (outcome.Status == "completed") TransferStatusText.Text = "Archivo guardado en: " + outcome.FilePath;
        else TransferStatusText.Text = "Recepción: " + outcome.Status;
      } catch (Exception ex) {
        TransferStatusText.Text = "Error al recibir: " + ex.Message;
        MessageBox.Show(this, ex.Message, "Fylink", MessageBoxButton.OK, MessageBoxImage.Warning);
      } finally { SetTransferBusy(false, TransferStatusText.Text); }
    }

    private void SetTransferBusy(bool busy, string status) {
      transferBusy = busy;
      SendButton.IsEnabled = !busy && sessions.Count > 0;
      ReceiveButton.IsEnabled = !busy && sessions.Count > 0;
      TransferStatusText.Text = status;
      if (!busy) TransferProgressBar.Visibility = Visibility.Collapsed;
    }

    private static string FormatBytes(long value) {
      if (value < 1024) return value + " B";
      if (value < 1024 * 1024) return (value / 1024.0).ToString("0.0") + " KB";
      if (value < 1024L * 1024 * 1024) return (value / (1024.0 * 1024)).ToString("0.00") + " MB";
      return (value / (1024.0 * 1024 * 1024)).ToString("0.00") + " GB";
    }

    private async Task<bool> AskConsentAsync(PairingPeerInfo peer, string sas, bool knownPeer) {
      return await Dispatcher.InvokeAsync(() => {
        string message = peer.DisplayName + " (" + peer.Platform + ") quiere emparejarse contigo.\n\n" +
          "Comprueba que el otro equipo muestra este mismo código:\n\n" + sas +
          (knownPeer ? "\n\nEste dispositivo ya estaba emparejado." : String.Empty);
        return MessageBox.Show(this, message, "Verificación de seguridad Fylink",
          MessageBoxButton.YesNo, MessageBoxImage.Question) == MessageBoxResult.Yes;
      }).Task;
    }

    private void PruneDevices() {
      DateTime now = DateTime.UtcNow;
      var expired = lastSeen.Where(x => now - x.Value > TimeSpan.FromSeconds(10)).Select(x => x.Key).ToList();
      foreach (string id in expired) {
        lastSeen.Remove(id);
        var item = devices.FirstOrDefault(x => x.DeviceId == id);
        if (item != null) devices.Remove(item);
      }
    }

    private void StopNetwork() {
      running = false;
      announceTimer?.Stop();
      pruneTimer?.Stop();
      lifetime?.Cancel();
      discovery?.Dispose();
      discovery = null;
      transport?.Dispose();
      transport = null;
      foreach (var session in sessions.ToList()) {
        try { session.Stream.Dispose(); } catch { }
      }
      sessions.Clear();
      SessionsList.Items.Clear();
      SendButton.IsEnabled = false;
      ReceiveButton.IsEnabled = false;
      lastSeen.Clear();
      devices.Clear();
      SessionText.Text = "0 conexiones seguras";
      SearchButton.Content = "Buscar dispositivos";
      if (!closing) StatusText.Text = "La red local está detenida.";
    }

    private void Window_Closing(object sender, System.ComponentModel.CancelEventArgs e) {
      closing = true;
      StopNetwork();
      lifetime?.Dispose();
      lifetime = null;
    }
    private sealed class ActiveSession {
      public ActiveSession(string name, System.IO.Stream stream, PairingSessionGate gate) {
        DisplayName = name;
        Stream = stream;
        Transfer = new FylinkTransferSession(stream, gate);
      }
      public string DisplayName { get; private set; }
      public System.IO.Stream Stream { get; private set; }
      public FylinkTransferSession Transfer { get; private set; }
      public override string ToString() { return DisplayName; }
    }
  }
}