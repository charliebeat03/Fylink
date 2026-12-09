using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;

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

    public static byte[] EncodeBinary(byte[] transferId, uint sequence, ulong offset, byte[] data) {
      if (transferId == null || transferId.Length != 16) throw new ArgumentException("Transfer ID must be 16 bytes.", nameof(transferId));
      if (data == null || data.Length < 1 || data.Length > MaxChunkBytes) throw new ArgumentException("Invalid chunk data.", nameof(data));
      var payload = new byte[28 + data.Length];
      Buffer.BlockCopy(transferId, 0, payload, 0, 16);
      payload[16] = (byte)(sequence >> 24); payload[17] = (byte)(sequence >> 16);
      payload[18] = (byte)(sequence >> 8); payload[19] = (byte)sequence;
      for (int i = 0; i < 8; i++) payload[20 + i] = (byte)(offset >> (56 - 8 * i));
      Buffer.BlockCopy(data, 0, payload, 28, data.Length);
      var frame = new byte[5 + payload.Length];
      WriteUInt32BigEndian(frame, 0, checked((uint)(payload.Length + 1)));
      frame[4] = BinaryKind;
      Buffer.BlockCopy(payload, 0, frame, 5, payload.Length);
      return frame;
    }

    public static IDictionary<string, object> DecodeJsonFrame(byte[] frame) {
      if (frame == null || frame.Length < 6 || frame[4] != JsonKind || frame.Length > MaxControlBytes + 5)
        throw new InvalidDataException("Invalid JSON frame.");
      uint declared = ReadUInt32BigEndian(frame, 0);
      if (declared != frame.Length - 4) throw new InvalidDataException("Frame length prefix mismatch.");
      string json = new UTF8Encoding(false, true).GetString(frame, 5, frame.Length - 5);
      var serializer = new JavaScriptSerializer { MaxJsonLength = MaxControlBytes, RecursionLimit = 32 };
      var message = serializer.DeserializeObject(json) as Dictionary<string, object>;
      if (message == null || !message.ContainsKey("v") || Convert.ToInt32(message["v"]) != 1 ||
          !message.ContainsKey("type") || !(message["type"] is string) ||
          !message.ContainsKey("id") || !(message["id"] is string) ||
          !message.ContainsKey("body") || !(message["body"] is Dictionary<string, object>))
        throw new InvalidDataException("Invalid Fylink v1 control message.");
      return message;
    }

    public static async Task<byte[]> ReadFrameAsync(Stream stream, CancellationToken cancellationToken) {
      if (stream == null) throw new ArgumentNullException(nameof(stream));
      var prefix = new byte[4];
      await ReadExactlyAsync(stream, prefix, 0, 4, cancellationToken).ConfigureAwait(false);
      uint length = ReadUInt32BigEndian(prefix, 0);
      const uint maxFrameLength = MaxControlBytes + 1u;
      if (length < 1 || length > maxFrameLength) throw new InvalidDataException("Invalid frame length.");
      var frame = new byte[checked((int)length)];
      await ReadExactlyAsync(stream, frame, 0, frame.Length, cancellationToken).ConfigureAwait(false);
      if (frame[0] == JsonKind && length > MaxControlBytes + 1u) throw new InvalidDataException("JSON frame exceeds v1 limit.");
      if (frame[0] == BinaryKind && (length < 30u || length > MaxChunkBytes + 29u)) throw new InvalidDataException("Binary frame length is invalid.");
      if (frame[0] != JsonKind && frame[0] != BinaryKind) throw new InvalidDataException("Unknown frame kind.");
      return frame;
    }

    public static async Task WriteFrameAsync(Stream stream, byte[] frame, CancellationToken cancellationToken) {
      if (stream == null) throw new ArgumentNullException(nameof(stream));
      if (frame == null || frame.Length < 6) throw new InvalidDataException("Invalid frame.");
      uint declared = ReadUInt32BigEndian(frame, 0);
      if (declared != frame.Length - 4) throw new InvalidDataException("Frame length prefix mismatch.");
      if (frame[4] == JsonKind && frame.Length > MaxControlBytes + 5) throw new InvalidDataException("JSON frame exceeds v1 limit.");
      if (frame[4] == BinaryKind && (frame.Length < 34 || frame.Length > MaxChunkBytes + 33)) throw new InvalidDataException("Binary frame length is invalid.");
      if (frame[4] != JsonKind && frame[4] != BinaryKind) throw new InvalidDataException("Unknown frame kind.");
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
