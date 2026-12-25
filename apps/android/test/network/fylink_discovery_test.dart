import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:fylink/src/network/fylink_discovery.dart';

void main() {
  test('announcement is bounded and parseable by another peer', () async {
    final discovery = await FylinkDiscovery.start(displayName: 'Android test', tcpPort: 43821, deviceId: '12345678-1234-4234-8234-123456789abc', platform: 'android');
    try {
      final bytes = discovery.createAnnouncement();
      expect(bytes.length, lessThanOrEqualTo(FylinkDiscovery.maxDatagramBytes));
      final parsed = FylinkDiscoveredDevice.tryParse(bytes, InternetAddress.loopbackIPv4);
      expect(parsed, isNotNull);
      expect(parsed!.deviceId, '12345678-1234-4234-8234-123456789abc');
      expect(parsed.displayName, 'Android test');
      expect(parsed.tcpPort, 43821);
    } finally {
      discovery.close();
    }
  });

  test('rejects malformed and oversized discovery packets', () {
    expect(FylinkDiscoveredDevice.tryParse(utf8.encode('not fylink'), InternetAddress.loopbackIPv4), isNull);
    expect(FylinkDiscoveredDevice.tryParse(List<int>.filled(1201, 0), InternetAddress.loopbackIPv4), isNull);
  });
}
