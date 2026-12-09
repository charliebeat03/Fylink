import 'dart:async';
import 'dart:typed_data';

import 'fylink_frame_codec.dart';

/// Reads framed messages from a TCP byte stream without assuming that one
/// socket event contains one complete frame.
class FylinkFrameStreamReader {
  FylinkFrameStreamReader(Stream<List<int>> source) : _iterator = StreamIterator(source);

  final StreamIterator<List<int>> _iterator;
  List<int> _chunk = const [];
  int _offset = 0;
  bool _closed = false;

  Future<Uint8List> readFrame() async {
    if (_closed) throw StateError('Frame reader is closed.');
    final prefix = await _readExactly(4);
    final length = ByteData.sublistView(prefix).getUint32(0, Endian.big);
    if (length < 1 || length > FylinkFrameCodec.maxControlBytes + 1) {
      throw const FormatException('Invalid Fylink frame length.');
    }
    final body = await _readExactly(length);
    final frame = Uint8List(4 + length)
      ..setRange(0, 4, prefix)
      ..setRange(4, 4 + length, body);
    FylinkFrameCodec.decodeFrame(frame);
    return frame;
  }

  Future<Uint8List> _readExactly(int count) async {
    final result = Uint8List(count);
    var written = 0;
    while (written < count) {
      if (_offset >= _chunk.length) {
        if (!await _iterator.moveNext()) {
          throw const FormatException('Peer disconnected during a Fylink frame.');
        }
        _chunk = _iterator.current;
        _offset = 0;
        if (_chunk.isEmpty) continue;
      }
      final take = (_chunk.length - _offset).clamp(0, count - written);
      result.setRange(written, written + take, _chunk, _offset);
      written += take;
      _offset += take;
    }
    return result;
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _iterator.cancel();
  }
}

/// Writes complete frames to a socket sink. Each frame is flushed by the
/// underlying sink when its owner chooses to flush/close it.
class FylinkFrameStreamWriter {
  FylinkFrameStreamWriter(this._sink);
  final StreamSink<List<int>> _sink;
  bool _closed = false;

  void writeJson(Map<String, Object?> message) {
    _ensureOpen();
    _sink.add(FylinkFrameCodec.encodeJson(message));
  }

  void writeBinary({
    required List<int> transferId,
    required int sequence,
    required int offset,
    required List<int> data,
  }) {
    _ensureOpen();
    _sink.add(FylinkFrameCodec.encodeBinary(
      uuidNetworkBytes: transferId,
      sequence: sequence,
      offset: offset,
      data: data,
    ));
  }

  void _ensureOpen() {
    if (_closed) throw StateError('Frame writer is closed.');
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _sink.flush();
  }
}
