import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'fylink_frame_codec.dart';
import 'fylink_frame_stream.dart';
import 'fylink_transfer_protocol.dart';
import '../security/pairing_approval.dart';

typedef FylinkTransferProgress = void Function(int transferred, int total);
typedef FylinkReceiveApproval = Future<bool> Function(TransferOffer offer);

class FylinkTransferOutcome {
  const FylinkTransferOutcome({required this.status, required this.bytesTransferred, this.filePath});
  final String status;
  final int bytesTransferred;
  final String? filePath;
}

/// Bounded-memory file transfer over an already paired TLS channel.
class FylinkTransferSession {
  FylinkTransferSession({required this.socket, required this.reader, required this.writer, required this.gate, this.timeout = const Duration(seconds: 45)});
  final SecureSocket socket;
  final FylinkFrameStreamReader reader;
  final FylinkFrameStreamWriter writer;
  final PairingSessionGate gate;
  final Duration timeout;

  Future<FylinkTransferOutcome> sendFile(File file, {String mimeType = 'application/octet-stream', FylinkTransferProgress? onProgress}) async {
    _ensurePaired();
    final stat = await file.stat();
    if (stat.type != FileSystemEntityType.file) throw ArgumentError('Only regular files can be sent.');
    final name = file.uri.pathSegments.isEmpty ? '' : Uri.decodeComponent(file.uri.pathSegments.last);
    final digest = await sha256.bind(file.openRead()).first;
    final id = _uuid();
    writer.writeJson(FylinkTransferProtocol.offer(transferId: id, fileName: name, size: stat.size, sha256: digest.toString(), mimeType: mimeType));
    final decision = await _readJson('transfer_decision');
    if (!FylinkTransferProtocol.parseDecision(decision, id)) return const FylinkTransferOutcome(status: 'rejected', bytesTransferred: 0);
    final chunkSize = FylinkTransferProtocol.parseReady(await _readJson('transfer_ready'), id);
    var sent = 0, sequence = 0;
    final input = await file.open(mode: FileMode.read);
    try {
      while (true) {
        final data = await input.read(chunkSize);
        if (data.isEmpty) break;
        writer.writeBinary(transferId: _uuidBytes(id), sequence: sequence++, offset: sent, data: data);
        sent += data.length;
        onProgress?.call(sent, stat.size);
      }
      await socket.flush();
    } finally {
      await input.close();
    }
    writer.writeJson(FylinkTransferProtocol.finish(transferId: id, bytesTransferred: sent, sha256: digest.toString()));
    final status = FylinkTransferProtocol.parseResult(await _readJson('transfer_result'), id);
    return FylinkTransferOutcome(status: status, bytesTransferred: sent);
  }

  Future<FylinkTransferOutcome> receiveFile({required Directory destination, Future<Directory?> Function(TransferOffer offer)? chooseDestination, required FylinkReceiveApproval approve, FylinkTransferProgress? onProgress}) async {
    _ensurePaired();
    final offer = FylinkTransferProtocol.parseOffer(await _readJson('transfer_offer'));
    if (!await approve(offer)) {
      writer.writeJson(FylinkTransferProtocol.decision(transferId: offer.transferId, accepted: false, reason: 'user_rejected'));
      return const FylinkTransferOutcome(status: 'rejected', bytesTransferred: 0);
    }
    final selectedDestination = await chooseDestination?.call(offer);
    if (chooseDestination != null && selectedDestination == null) {
      writer.writeJson(FylinkTransferProtocol.decision(transferId: offer.transferId, accepted: false, reason: 'destination_cancelled'));
      return const FylinkTransferOutcome(status: 'rejected', bytesTransferred: 0);
    }
    final outputDirectory = selectedDestination ?? destination;
    if (!await outputDirectory.exists()) await outputDirectory.create(recursive: true);
    final target = await _uniqueDestination(outputDirectory, offer.fileName);
    final temporary = File('${outputDirectory.path}${Platform.pathSeparator}.fylink-${_uuid()}.part');
    RandomAccessFile? output;
    var received = 0, sequence = 0;
    try {
      final sink = await temporary.open(mode: FileMode.writeOnly);
      output = sink;
      writer.writeJson(FylinkTransferProtocol.decision(transferId: offer.transferId, accepted: true));
      writer.writeJson(FylinkTransferProtocol.ready(transferId: offer.transferId));
      while (true) {
        final frame = FylinkFrameCodec.decodeFrame(await reader.readFrame().timeout(timeout));
        if (frame is BinaryFylinkFrame) {
          if (!_bytesEqual(frame.transferId, _uuidBytes(offer.transferId)) || frame.sequence != sequence || frame.offset != received || frame.data.length > FylinkTransferProtocol.maxChunkBytes || received + frame.data.length > offer.size) {
            throw const FormatException('Binary chunk is out of order or exceeds the offered size.');
          }
          await sink.writeFrom(frame.data);
          received += frame.data.length;
          sequence++;
          onProgress?.call(received, offer.size);
          continue;
        }
        if (frame is! JsonFylinkFrame || frame.message['type'] != 'transfer_finish') throw const FormatException('Unexpected frame while receiving file data.');
        final finish = FylinkTransferProtocol.parseFinish(frame.message, offer.transferId);
        await sink.flush();
        await sink.close();
        output = null;
        final actualHash = await sha256.bind(temporary.openRead()).first;
        final valid = received == offer.size && finish.bytesTransferred == received && finish.sha256 == offer.sha256 && actualHash.toString() == offer.sha256;
        if (!valid) {
          await temporary.delete();
          writer.writeJson(FylinkTransferProtocol.result(transferId: offer.transferId, status: 'hash_mismatch', sha256: actualHash.toString()));
          return FylinkTransferOutcome(status: 'hash_mismatch', bytesTransferred: received);
        }
        final saved = await temporary.rename(target.path);
        writer.writeJson(FylinkTransferProtocol.result(transferId: offer.transferId, status: 'completed', sha256: actualHash.toString()));
        return FylinkTransferOutcome(status: 'completed', bytesTransferred: received, filePath: saved.path);
      }
    } catch (_) {
      if (output != null) await output.close();
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _readJson(String type) async {
    final frame = FylinkFrameCodec.decodeFrame(await reader.readFrame().timeout(timeout));
    if (frame is! JsonFylinkFrame || frame.message['type'] != type) throw FormatException('Expected $type during transfer.');
    return frame.message;
  }

  void _ensurePaired() {
    if (!gate.allowsBinary() || !gate.allowsControl('transfer_offer')) throw StateError('Transfer blocked until pairing completes.');
  }

  static Future<File> _uniqueDestination(Directory directory, String name) async {
    var candidate = File('${directory.path}${Platform.pathSeparator}$name');
    if (!await candidate.exists()) return candidate;
    final dot = name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final ext = dot > 0 ? name.substring(dot) : '';
    for (var i = 1; i < 10000; i++) {
      candidate = File('${directory.path}${Platform.pathSeparator}$stem ($i)$ext');
      if (!await candidate.exists()) return candidate;
    }
    throw FileSystemException('No free destination name is available.', name);
  }

  static List<int> _uuidBytes(String id) {
    final hex = id.replaceAll('-', '');
    return List<int>.generate(16, (i) => int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16));
  }
  static bool _bytesEqual(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var difference = 0;
    for (var i = 0; i < a.length; i++) { difference |= a[i] ^ b[i]; }
    return difference == 0;
  }
  static String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
