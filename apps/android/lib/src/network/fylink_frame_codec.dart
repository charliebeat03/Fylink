import 'dart:convert';
import 'dart:typed_data';

/// Fylink v1 framing codec. TCP stream buffering is handled by FrameStreamReader.
class FylinkFrameCodec {
  static const int jsonKind = 0x01;
  static const int binaryKind = 0x02;
  static const int maxControlBytes = 1024 * 1024;
  static const int maxChunkBytes = 256 * 1024;

  static Uint8List encodeJson(Map<String, Object?> message) {
    final payload = Uint8List.fromList(utf8.encode(jsonEncode(message)));
    if (payload.isEmpty || payload.length > maxControlBytes) {
      throw const FormatException('Control frame exceeds the v1 limit.');
    }
    return _wrap(jsonKind, payload);
  }

  static Uint8List encodeBinary({
    required List<int> uuidNetworkBytes,
    required int sequence,
    required int offset,
    required List<int> data,
  }) {
    if (uuidNetworkBytes.length != 16 || sequence < 0 || sequence > 0xffffffff ||
        offset < 0 || offset > 0x7fffffffffffffff || data.isEmpty ||
        data.length > maxChunkBytes || data.any((b) => b < 0 || b > 255)) {
      throw const FormatException('Invalid Fylink binary frame fields.');
    }
    final payload = Uint8List(28 + data.length);
    payload.setRange(0, 16, uuidNetworkBytes);
    final view = ByteData.sublistView(payload);
    view.setUint32(16, sequence, Endian.big);
    view.setUint64(20, offset, Endian.big);
    payload.setRange(28, payload.length, data);
    return _wrap(binaryKind, payload);
  }

  static Uint8List _wrap(int kind, Uint8List payload) {
    final frame = Uint8List(5 + payload.length);
    ByteData.sublistView(frame).setUint32(0, payload.length + 1, Endian.big);
    frame[4] = kind;
    frame.setRange(5, frame.length, payload);
    return frame;
  }

  static Map<String, dynamic> decodeJsonPayload(Uint8List payload) {
    if (payload.isEmpty || payload.length > maxControlBytes) {
      throw const FormatException('Invalid control payload length.');
    }
    final decoded = jsonDecode(utf8.decode(payload, allowMalformed: false));
    if (decoded is! Map<String, dynamic> || decoded['v'] != 1 ||
        decoded['type'] is! String || decoded['id'] is! String ||
        decoded['body'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid Fylink v1 control message.');
    }
    return decoded;
  }

  static FylinkFrame decodeFrame(Uint8List frame) {
    if (frame.length < 5) throw const FormatException('Truncated Fylink frame.');
    final view = ByteData.sublistView(frame);
    final length = view.getUint32(0, Endian.big);
    if (length != frame.length - 4 || length < 1) {
      throw const FormatException('Fylink frame length mismatch.');
    }
    final kind = frame[4];
    final payload = Uint8List.sublistView(frame, 5);
    if (kind == jsonKind) {
      return JsonFylinkFrame(decodeJsonPayload(payload));
    }
    if (kind == binaryKind) {
      if (payload.length < 29 || payload.length > 28 + maxChunkBytes) {
        throw const FormatException('Invalid binary frame size.');
      }
      final payloadView = ByteData.sublistView(payload);
      return BinaryFylinkFrame(
        transferId: Uint8List.fromList(payload.sublist(0, 16)),
        sequence: payloadView.getUint32(16, Endian.big),
        offset: payloadView.getUint64(20, Endian.big),
        data: Uint8List.fromList(payload.sublist(28)),
      );
    }
    throw const FormatException('Unknown Fylink frame kind.');
  }
}

sealed class FylinkFrame {
  const FylinkFrame();
}

class JsonFylinkFrame extends FylinkFrame {
  const JsonFylinkFrame(this.message);
  final Map<String, dynamic> message;
}

class BinaryFylinkFrame extends FylinkFrame {
  const BinaryFylinkFrame({
    required this.transferId,
    required this.sequence,
    required this.offset,
    required this.data,
  });
  final Uint8List transferId;
  final int sequence;
  final int offset;
  final Uint8List data;
}
