using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Threading;
using System.Threading.Tasks;
using Fylink.Windows.Networking;
using Fylink.Windows.Security;

namespace Fylink.Windows.Tests {
  internal static class Program {
    private static int Main() {
      try {
        Run().GetAwaiter().GetResult();
        Console.WriteLine("PASS: Windows transfer loopback, binary chunks, SHA-256, empty file.");
        return 0;
      } catch (Exception ex) {
        Console.Error.WriteLine(ex);
        return 1;
      }
    }

    private static async Task Run() {
      string root = Path.Combine(Path.GetTempPath(), "Fylink-Windows-Tests-" + Guid.NewGuid().ToString("N"));
      Directory.CreateDirectory(root);
      foreach (string unsafeName in new[] { "CON", "con.txt", "AUX.log", "trailing.", "trailing ", "bad?.jpg", "pipe|name" }) {
        bool rejected = false;
        try { FylinkTransferProtocol.Offer(Guid.NewGuid().ToString("D"), unsafeName, 1, new string('a', 64)); }
        catch (ArgumentException) { rejected = true; }
        if (!rejected) throw new Exception("Unsafe Windows filename was accepted: " + unsafeName);
      }
      var listener = new TcpListener(IPAddress.Loopback, 0);
      listener.Start();
      try {
        var accept = listener.AcceptTcpClientAsync();
        using (var senderClient = new TcpClient()) {
          await senderClient.ConnectAsync(IPAddress.Loopback, ((IPEndPoint)listener.LocalEndpoint).Port).ConfigureAwait(false);
          using (var receiverClient = await accept.ConfigureAwait(false)) {
            var gate = CreatePairedGate();
            var sender = new FylinkTransferSession(senderClient.GetStream(), gate);
            var receiver = new FylinkTransferSession(receiverClient.GetStream(), gate);
            byte[] payload = new byte[700000];
            for (int i = 0; i < payload.Length; i++) payload[i] = (byte)(i % 251);
            string source = Path.Combine(root, "sample.bin");
            File.WriteAllBytes(source, payload);
            var receiveTask = receiver.ReceiveFileAsync(Path.Combine(root, "received"),
              offer => Task.FromResult(offer.FileName == "sample.bin" && offer.Size == payload.Length),
              null, CancellationToken.None);
            var sendTask = sender.SendFileAsync(source, null, CancellationToken.None);
            var outcomes = await Task.WhenAll(receiveTask, sendTask).ConfigureAwait(false);
            if (outcomes[0].Status != "completed" || outcomes[1].Status != "completed") throw new Exception("700 KB transfer did not complete.");
            byte[] received = File.ReadAllBytes(outcomes[0].FilePath);
            if (received.Length != payload.Length) throw new Exception("Received file length differs.");
            for (int i = 0; i < payload.Length; i++) if (received[i] != payload[i]) throw new Exception("Received file content differs at byte " + i + ".");

            string empty = Path.Combine(root, "empty.dat");
            File.WriteAllBytes(empty, new byte[0]);
            var receiveEmpty = receiver.ReceiveFileAsync(Path.Combine(root, "received"),
              offer => Task.FromResult(offer.FileName == "empty.dat" && offer.Size == 0),
              null, CancellationToken.None);
            var sendEmpty = sender.SendFileAsync(empty, null, CancellationToken.None);
            var emptyOutcomes = await Task.WhenAll(receiveEmpty, sendEmpty).ConfigureAwait(false);
            if (emptyOutcomes[0].Status != "completed" || emptyOutcomes[0].BytesTransferred != 0 ||
                new FileInfo(emptyOutcomes[0].FilePath).Length != 0) throw new Exception("Empty-file transfer failed.");
          }
        }
      } finally {
        listener.Stop();
        try { Directory.Delete(root, true); } catch { }
      }
    }

    private static PairingSessionGate CreatePairedGate() {
      var approval = new PairingApproval(new PeerPinRecord(), _ => { });
      approval.ConfirmLocal(true);
      approval.ConfirmRemote(true);
      var gate = new PairingSessionGate(approval);
      if (!gate.AllowsBinary() || !gate.AllowsControl("transfer_offer")) throw new Exception("Test gate did not open.");
      return gate;
    }
  }
}
