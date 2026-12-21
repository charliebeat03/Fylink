import 'dart:convert';
import 'dart:math';

/// Validated control-message contract for a single v1 file transfer.
/// This layer is deliberately independent from UI and file-system APIs.
class FylinkTransferProtocol {
  FylinkTransferProtocol._();

  static const int maxChunkBytes = 256 * 1024;
  static const int maxFileNameBytes = 255;
  static const int maxFileSize = 0x7fffffffffffffff;

  static Map<String, Object?> offer({required String transferId, required String fileName, required int size, required String sha256, String mimeType = 'application/octet-stream'}) {
    _validateId(transferId);
    _validateFileName(fileName);
    if (size < 0 || size > maxFileSize) throw ArgumentError.value(size, 'size');
    if (!_isSha256(sha256)) throw ArgumentError.value(sha256, 'sha256');
    if (mimeType.isEmpty || utf8.encode(mimeType).length > 127) throw ArgumentError.value(mimeType, 'mimeType');
    return _envelope('transfer_offer', {'transferId': transferId, 'fileName': fileName, 'size': size, 'sha256': sha256.toLowerCase(), 'mimeType': mimeType, 'kind': 'file'});
  }

  static TransferOffer parseOffer(Map<String, dynamic> message) {
    final body = _body(message, 'transfer_offer');
    final id = body['transferId'], name = body['fileName'], size = body['size'], hash = body['sha256'], mime = body['mimeType'];
    if (id is! String || name is! String || size is! int || hash is! String || mime is! String || body['kind'] != 'file') throw const FormatException('Malformed transfer_offer.');
    _validateId(id); _validateFileName(name);
    if (size < 0 || size > maxFileSize || !_isSha256(hash) || mime.isEmpty || utf8.encode(mime).length > 127) throw const FormatException('Invalid transfer_offer metadata.');
    return TransferOffer(transferId: id, fileName: name, size: size, sha256: hash.toLowerCase(), mimeType: mime);
  }

  static Map<String, Object?> decision({required String transferId, required bool accepted, String? reason}) {
    _validateId(transferId);
    if (reason != null && utf8.encode(reason).length > 256) throw ArgumentError.value(reason, 'reason');
    return _envelope('transfer_decision', {'transferId': transferId, 'accepted': accepted, if (reason != null) 'reason': reason});
  }

  static bool parseDecision(Map<String, dynamic> message, String expectedId) {
    final body = _body(message, 'transfer_decision');
    if (body['transferId'] != expectedId || body['accepted'] is! bool) throw const FormatException('Invalid transfer_decision.');
    final reason = body['reason'];
    if (reason != null && (reason is! String || utf8.encode(reason).length > 256)) throw const FormatException('Invalid transfer rejection reason.');
    return body['accepted'] as bool;
  }

  static Map<String, Object?> ready({required String transferId, int chunkSize = maxChunkBytes}) {
    _validateId(transferId);
    if (chunkSize < 1 || chunkSize > maxChunkBytes) throw ArgumentError.value(chunkSize, 'chunkSize');
    return _envelope('transfer_ready', {'transferId': transferId, 'chunkSize': chunkSize});
  }

  static int parseReady(Map<String, dynamic> message, String expectedId) {
    final body = _body(message, 'transfer_ready'), size = body['chunkSize'];
    if (body['transferId'] != expectedId || size is! int || size < 1 || size > maxChunkBytes) throw const FormatException('Invalid transfer_ready.');
    return size;
  }

  static Map<String, Object?> finish({required String transferId, required int bytesTransferred, required String sha256}) {
    _validateId(transferId);
    if (bytesTransferred < 0 || bytesTransferred > maxFileSize || !_isSha256(sha256)) throw ArgumentError('Invalid transfer_finish values.');
    return _envelope('transfer_finish', {'transferId': transferId, 'bytesTransferred': bytesTransferred, 'sha256': sha256.toLowerCase()});
  }

  static TransferFinish parseFinish(Map<String, dynamic> message, String expectedId) {
    final body = _body(message, 'transfer_finish'), bytes = body['bytesTransferred'], hash = body['sha256'];
    if (body['transferId'] != expectedId || bytes is! int || bytes < 0 || bytes > maxFileSize || hash is! String || !_isSha256(hash)) throw const FormatException('Invalid transfer_finish.');
    return TransferFinish(bytesTransferred: bytes, sha256: hash.toLowerCase());
  }

  static Map<String, Object?> result({required String transferId, required String status, String? sha256}) {
    _validateId(transferId);
    const statuses = {'completed', 'hash_mismatch', 'rejected', 'failed', 'cancelled'};
    if (!statuses.contains(status) || (sha256 != null && !_isSha256(sha256))) throw ArgumentError('Invalid transfer_result.');
    return _envelope('transfer_result', {'transferId': transferId, 'status': status, if (sha256 != null) 'sha256': sha256.toLowerCase()});
  }

  static String parseResult(Map<String, dynamic> message, String expectedId) {
    final body = _body(message, 'transfer_result'), status = body['status'];
    const statuses = {'completed', 'hash_mismatch', 'rejected', 'failed', 'cancelled'};
    if (body['transferId'] != expectedId || status is! String || !statuses.contains(status)) throw const FormatException('Invalid transfer_result.');
    if (body['sha256'] != null && (body['sha256'] is! String || !_isSha256(body['sha256'] as String))) throw const FormatException('Invalid transfer_result hash.');
    return status;
  }

  static Map<String, Object?> cancel({required String transferId, String reason = 'user_cancelled'}) {
    _validateId(transferId);
    if (reason.isEmpty || utf8.encode(reason).length > 64) throw ArgumentError.value(reason, 'reason');
    return _envelope('transfer_cancel', {'transferId': transferId, 'reason': reason});
  }

  static Map<String, dynamic> _body(Map<String, dynamic> message, String type) {
    if (message['v'] != 1 || message['type'] != type || message['id'] is! String || !_isUuid(message['id'] as String) || message['body'] is! Map<String, dynamic>) throw FormatException('Expected valid $type v1 envelope.');
    return message['body'] as Map<String, dynamic>;
  }

  static Map<String, Object?> _envelope(String type, Map<String, Object?> body) => {'v': 1, 'type': type, 'id': _newUuid(), 'body': body};

  static void _validateFileName(String name) {
    final bytes = utf8.encode(name);
    final reservedWindowsName = RegExp(r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\\..*)?
  }

  static bool _isSha256(String value) => RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(value);
  static void _validateId(String value) { if (!_isUuid(value)) throw ArgumentError.value(value, 'transferId'); }
  static bool _isUuid(String value) => RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$').hasMatch(value);

  static String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64; bytes[8] = (bytes[8] & 63) | 128;
    final h = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}

class TransferOffer {
  const TransferOffer({required this.transferId, required this.fileName, required this.size, required this.sha256, required this.mimeType});
  final String transferId, fileName, sha256, mimeType;
  final int size;
}

class TransferFinish {
  const TransferFinish({required this.bytesTransferred, required this.sha256});
  final int bytesTransferred;
  final String sha256;
}
, caseSensitive: false).hasMatch(name);
    final invalidWindowsCharacter = name.codeUnits.any((unit) => unit < 32) || RegExp(r'[<>:"/\\\\|?*]').hasMatch(name);
    if (name.isEmpty || name == '.' || name == '..' || name.endsWith('.') || name.endsWith(' ') || reservedWindowsName || invalidWindowsCharacter || bytes.length > maxFileNameBytes) {
      throw ArgumentError.value(name, 'fileName', 'Unsafe or oversized file name.');
    }
  }

  static bool _isSha256(String value) => RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(value);
  static void _validateId(String value) { if (!_isUuid(value)) throw ArgumentError.value(value, 'transferId'); }
  static bool _isUuid(String value) => RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$').hasMatch(value);

  static String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64; bytes[8] = (bytes[8] & 63) | 128;
    final h = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}

class TransferOffer {
  const TransferOffer({required this.transferId, required this.fileName, required this.size, required this.sha256, required this.mimeType});
  final String transferId, fileName, sha256, mimeType;
  final int size;
}

class TransferFinish {
  const TransferFinish({required this.bytesTransferred, required this.sha256});
  final int bytesTransferred;
  final String sha256;
}
