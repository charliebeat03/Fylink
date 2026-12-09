using System;
using System.IO;
using System.Text;
using System.Threading;
using System.Threading.Tasks;

namespace Fylink.Windows.Networking {
  public static class FylinkFrameCodec {
    public const byte JsonKind = 0x01;
    public const byte BinaryKind = 0x02;
    public const int MaxControlBytes = 1024 * 1024;
    public const int MaxChunkBytes = 256 * 1024;

    public static byte[] EncodeJson(string json) {
      if (json == null) throw new ArgumentNullException(nameof(json));
      var payload = new UTF8Encoding(false, true).GetBytes(json);
      if (payload.Length == 0 || payload.Length > MaxControlBytes) throw new InvalidDataException("Control frame exceeds v1 limit.");
      var frame = new byte[5 + payload.Length];
      WriteUInt32BigEndian(frame, 0, checked((uint)(payload.Length + 1)));
      frame[4] = JsonKind;
      Buffer.BlockCopy(payload, 0, frame, 5, payload.Length);
      return frame;
    }

    public static async Task<byte[]> ReadFrameAsync(Stream stream, CancellationToken cancellationToken) {
      if (stream == null) throw new ArgumentNullException(nameof(stream));
      var prefix = new byte[4];
      await ReadExactlyAsync(stream, prefix, 0, 4, cancellationToken).ConfigureAwait(false);
      uint length = ReadUInt32BigEndian(prefix, 0);
      const uint maxFrameLength = MaxControlBytes + 1u + MaxChunkBytes + 28u;
      if (length < 1 || length > maxFrameLength) throw new InvalidDataException("Invalid frame length.");
      var frame = new byte[checked((int)length)];
      await ReadExactlyAsync(stream, frame, 0, frame.Length, cancellationToken).ConfigureAwait(false);
      return frame;
    }

    public static async Task WriteFrameAsync(Stream stream, byte[] frame, CancellationToken cancellationToken) {
      if (stream == null) throw new ArgumentNullException(nameof(stream));
      if (frame == null || frame.Length < 6) throw new InvalidDataException("Invalid frame.");
      uint declared = ReadUInt32BigEndian(frame, 0);
      if (declared != frame.Length - 4) throw new InvalidDataException("Frame length prefix mismatch.");
      await stream.WriteAsync(frame, 0, frame.Length, cancellationToken).ConfigureAwait(false);
      await stream.FlushAsync(cancellationToken).ConfigureAwait(false);
    }

    private static async Task ReadExactlyAsync(Stream stream, byte[] buffer, int offset, int count, CancellationToken token) {
      while (count > 0) {
        int read = await stream.ReadAsync(buffer, offset, count, token).ConfigureAwait(false);
        if (read == 0) throw new EndOfStreamException("Peer disconnected during frame.");
        offset += read; count -= read;
      }
    }

    private static void WriteUInt32BigEndian(byte[] b, int o, uint v) {
      b[o] = (byte)(v >> 24); b[o+1] = (byte)(v >> 16); b[o+2] = (byte)(v >> 8); b[o+3] = (byte)v;
    }
    private static uint ReadUInt32BigEndian(byte[] b, int o) {
      return ((uint)b[o] << 24) | ((uint)b[o+1] << 16) | ((uint)b[o+2] << 8) | b[o+3];
    }
  }
}
