import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/network/fylink_transfer_protocol.dart';

const transferId = '7f4c9b5a-1c3d-4e2f-8a6b-9d0c1e2f3a4b';
const digest = '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

void main() {
  test('round-trips offer and bounds metadata', () {
    final offer = FylinkTransferProtocol.offer(transferId: transferId, fileName: 'foto.jpg', size: 12345, sha256: digest, mimeType: 'image/jpeg');
    final parsed = FylinkTransferProtocol.parseOffer(offer);
    expect(parsed.fileName, 'foto.jpg');
    expect(parsed.size, 12345);
    expect(parsed.sha256, digest);
    expect(() => FylinkTransferProtocol.offer(transferId: transferId, fileName: '../secreto.txt', size: 1, sha256: digest), throwsArgumentError);
    expect(() => FylinkTransferProtocol.offer(transferId: transferId, fileName: List.filled(256, 'a').join(), size: 1, sha256: digest), throwsArgumentError);
    for (final unsafeName in ['CON', 'con.txt', 'AUX.log', 'trailing.', 'trailing ', 'bad?.jpg', 'pipe|name']) {
      expect(() => FylinkTransferProtocol.offer(transferId: transferId, fileName: unsafeName, size: 1, sha256: digest), throwsArgumentError, reason: unsafeName);
    }
  });

  test('validates decision, ready, finish and result against transfer ID', () {
    final decision = FylinkTransferProtocol.decision(transferId: transferId, accepted: true);
    expect(FylinkTransferProtocol.parseDecision(decision, transferId), isTrue);
    expect(() => FylinkTransferProtocol.parseDecision(decision, '00000000-0000-4000-8000-000000000001'), throwsFormatException);
    final ready = FylinkTransferProtocol.ready(transferId: transferId);
    expect(FylinkTransferProtocol.parseReady(ready, transferId), 256 * 1024);
    final finish = FylinkTransferProtocol.finish(transferId: transferId, bytesTransferred: 12345, sha256: digest);
    expect(FylinkTransferProtocol.parseFinish(finish, transferId).bytesTransferred, 12345);
    final result = FylinkTransferProtocol.result(transferId: transferId, status: 'completed', sha256: digest);
    expect(FylinkTransferProtocol.parseResult(result, transferId), 'completed');
  });

  test('rejects malformed IDs, hashes, chunk sizes and finish lengths', () {
    expect(() => FylinkTransferProtocol.offer(transferId: 'not-a-uuid', fileName: 'foto.jpg', size: 1, sha256: digest), throwsArgumentError);
    expect(() => FylinkTransferProtocol.offer(transferId: transferId, fileName: 'foto.jpg', size: -1, sha256: digest), throwsArgumentError);
    expect(() => FylinkTransferProtocol.offer(transferId: transferId, fileName: 'foto.jpg', size: 1, sha256: 'bad'), throwsArgumentError);
    expect(() => FylinkTransferProtocol.ready(transferId: transferId, chunkSize: 300000), throwsArgumentError);
    expect(() => FylinkTransferProtocol.parseFinish({'v': 1, 'type': 'transfer_finish', 'id': transferId, 'body': {'transferId': transferId, 'bytesTransferred': -1, 'sha256': digest}}, transferId), throwsFormatException);
  });
}
