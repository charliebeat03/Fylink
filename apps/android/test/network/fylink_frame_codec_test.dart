import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/network/fylink_frame_codec.dart';

void main() {
  test('encodes a JSON frame with big-endian length and kind', () {
    final frame = FylinkFrameCodec.encodeJson({
      'v': 1,
      'type': 'ping',
      'id': 'd1a4c7a2-2b1d-4f63-a55c-7d9f4d2a1001',
      'body': <String, Object?>{},
    });
    final view = ByteData.sublistView(frame);
    expect(view.getUint32(0, Endian.big), frame.length - 4);
    expect(frame[4], FylinkFrameCodec.jsonKind);
    final decoded = FylinkFrameCodec.decodeJsonPayload(Uint8List.sublistView(frame, 5));
    expect(decoded['type'], 'ping');
  });

  test('encodes binary UUID and integer fields in network byte order', () {
    final uuid = List<int>.generate(16, (i) => i);
    final frame = FylinkFrameCodec.encodeBinary(
      uuidNetworkBytes: uuid, sequence: 7, offset: 0, data: [1, 2, 3],
    );
    expect(frame[4], FylinkFrameCodec.binaryKind);
    final payload = Uint8List.sublistView(frame, 5);
    expect(payload.sublist(0, 16), uuid);
    final view = ByteData.sublistView(payload);
    expect(view.getUint32(16, Endian.big), 7);
    expect(view.getUint64(20, Endian.big), 0);
    expect(payload.sublist(28), [1, 2, 3]);
  });

  test('rejects malformed control messages', () {
    expect(
      () => FylinkFrameCodec.decodeJsonPayload(Uint8List.fromList(utf8.encode('[]'))),
      throwsFormatException,
    );
  });
}
