import 'dart:convert';
import 'dart:typed_data';

/// Fylink v1 framing codec. The caller owns socket buffering and exact reads.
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
        offset < 0 || offset > 0xffffffffffffffff || data.isEmpty || data.length > maxChunkBytes) {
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
        decoded['type'] is! String || decoded['id'] is! String || decoded['body'] is! Map) {
      throw const FormatException('Invalid Fylink v1 control message.');
    }
    return decoded;
  }
}
