import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/network/fylink_frame_codec.dart';
import 'package:fylink/src/network/fylink_frame_stream.dart';

void main() {
  test('reads a frame split across arbitrary TCP chunks', () async {
    final frame = FylinkFrameCodec.encodeJson({
      'v': 1, 'type': 'ping', 'id': '00000000-0000-4000-8000-000000000001', 'body': <String, Object?>{},
    });
    final source = Stream<List<int>>.fromIterable([
      frame.sublist(0, 2), frame.sublist(2, 5), frame.sublist(5, 9), frame.sublist(9),
    ]);
    final reader = FylinkFrameStreamReader(source);
    expect(await reader.readFrame(), orderedEquals(frame));
    await reader.close();
  });

  test('reads concatenated frames without losing buffered bytes', () async {
    final a = FylinkFrameCodec.encodeJson({'v': 1, 'type': 'ping', 'id': 'a', 'body': <String, Object?>{}});
    final b = FylinkFrameCodec.encodeJson({'v': 1, 'type': 'pong', 'id': 'b', 'body': <String, Object?>{}});
    final reader = FylinkFrameStreamReader(Stream<Uint8List>.value(Uint8List.fromList([...a, ...b])));
    expect(await reader.readFrame(), orderedEquals(a));
    expect(await reader.readFrame(), orderedEquals(b));
    await reader.close();
  });
}
