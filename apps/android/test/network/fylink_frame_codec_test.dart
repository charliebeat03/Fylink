import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/network/fylink_frame_codec.dart';

String hex(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('matches the shared v1 JSON frame vector byte-for-byte', () {
    final frame = FylinkFrameCodec.encodeJson({
      'v': 1,
      'type': 'ping',
      'id': 'd1a4c7a2-2b1d-4f63-a55c-7d9f4d2a1001',
      'body': <String, Object?>{},
    });
    expect(hex(frame), '0000004c017b2276223a312c2274797065223a2270696e67222c226964223a2264316134633761322d326231642d346636332d613535632d376439663464326131303031222c22626f6479223a7b7d7d');
    final view = ByteData.sublistView(frame);
    expect(view.getUint32(0, Endian.big), frame.length - 4);
    final decoded = FylinkFrameCodec.decodeJsonPayload(Uint8List.sublistView(frame, 5));
    expect(decoded['type'], 'ping');
  });

  test('matches the shared v1 binary frame vector byte-for-byte', () {
    final frame = FylinkFrameCodec.encodeBinary(
      uuidNetworkBytes: List<int>.generate(16, (i) => i),
      sequence: 7,
      offset: 0,
      data: [1, 2, 3],
    );
    expect(hex(frame), '0000002002000102030405060708090a0b0c0d0e0f000000070000000000000000010203');
    final decoded = FylinkFrameCodec.decodeFrame(frame) as BinaryFylinkFrame;
    expect(decoded.sequence, 7);
    expect(decoded.offset, 0);
    expect(hex(decoded.transferId), '000102030405060708090a0b0c0d0e0f');
    expect(decoded.data, [1, 2, 3]);
  });

  test('rejects frames with mismatched length prefixes', () {
    final frame = FylinkFrameCodec.encodeJson({
      'v': 1, 'type': 'ping',
      'id': 'd1a4c7a2-2b1d-4f63-a55c-7d9f4d2a1001',
      'body': <String, Object?>{},
    });
    frame[3] = frame[3] - 1;
    expect(() => FylinkFrameCodec.decodeFrame(frame), throwsFormatException);
  });

  test('rejects malformed control messages', () {
    expect(
      () => FylinkFrameCodec.decodeJsonPayload(Uint8List.fromList(utf8.encode('[]'))),
      throwsFormatException,
    );
  });
}
