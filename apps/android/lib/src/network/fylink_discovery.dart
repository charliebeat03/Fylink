import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

/// Best-effort IPv4 broadcast discovery. Discovery data is untrusted and
/// never grants permission to connect or transfer files.
class FylinkDiscovery {
  FylinkDiscovery._(this._socket, this.deviceId, this.displayName, this.tcpPort);

  static const int discoveryPort = 43822;
  static const int maxDatagramBytes = 1200;
  static const String magic = 'FYLINK1\n';

  final RawDatagramSocket _socket;
  final String deviceId;
  final String displayName;
  final int tcpPort;

  static Future<FylinkDiscovery> start({
    required String displayName,
    required int tcpPort,
    String? deviceId,
    InternetAddress? bindAddress,
  }) async {
    if (displayName.trim().isEmpty || tcpPort < 1 || tcpPort > 65535) {
      throw ArgumentError('Invalid Fylink discovery identity or TCP port.');
    }
    final socket = await RawDatagramSocket.bind(
      bindAddress ?? InternetAddress.anyIPv4,
      discoveryPort,
      reuseAddress: true,
      reusePort: true,
    );
    socket.broadcastEnabled = true;
    return FylinkDiscovery._(
      socket,
      deviceId ?? _newDeviceId(),
      displayName.trim(),
      tcpPort,
    );
  }

  static String _newDeviceId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Uint8List createAnnouncement() {
    final body = <String, Object>{
      'deviceId': deviceId,
      'displayName': displayName,
      'platform': defaultTargetPlatform.name,
      'tcpPort': tcpPort,
      'protocolMin': 1,
      'protocolMax': 1,
      'nonce': _nonce(),
    };
    final bytes = Uint8List.fromList(utf8.encode(magic + jsonEncode(body)));
    if (bytes.length > maxDatagramBytes) {
      throw StateError('Fylink discovery datagram exceeds 1200 bytes.');
    }
    return bytes;
  }

  static String _nonce() {
    final random = Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => random.nextInt(256))).replaceAll('=', '');
  }

  void announce() {
    _socket.send(createAnnouncement(), InternetAddress('255.255.255.255'), discoveryPort);
  }

  Stream<FylinkDiscoveredDevice> get devices => _socket
      .where((event) => event == RawSocketEvent.read)
      .map((_) => _socket.receive())
      .where((datagram) => datagram != null)
      .map((datagram) => FylinkDiscoveredDevice.tryParse(datagram!.data, datagram.address))
      .where((device) => device != null && device.deviceId != deviceId)
      .cast<FylinkDiscoveredDevice>();

  void close() => _socket.close();
}

@immutable
class FylinkDiscoveredDevice {
  const FylinkDiscoveredDevice({
    required this.deviceId,
    required this.displayName,
    required this.platform,
    required this.address,
    required this.tcpPort,
  });

  final String deviceId;
  final String displayName;
  final String platform;
  final InternetAddress address;
  final int tcpPort;

  static FylinkDiscoveredDevice? tryParse(List<int> bytes, InternetAddress address) {
    if (bytes.length > FylinkDiscovery.maxDatagramBytes) return null;
    try {
      final text = utf8.decode(bytes, allowMalformed: false);
      if (!text.startsWith(FylinkDiscovery.magic)) return null;
      final value = jsonDecode(text.substring(FylinkDiscovery.magic.length));
      if (value is! Map<String, dynamic> ||
          value['deviceId'] is! String ||
          value['displayName'] is! String ||
          value['platform'] is! String ||
          value['tcpPort'] is! int ||
          value['protocolMin'] is! int ||
          value['protocolMax'] is! int ||
          value['nonce'] is! String) {
        return null;
      }
      final port = value['tcpPort'] as int;
      if (port < 1 || port > 65535 ||
          (value['protocolMin'] as int) > 1 ||
          (value['protocolMax'] as int) < 1 ||
          (value['nonce'] as String).isEmpty) {
        return null;
      }
      return FylinkDiscoveredDevice(
        deviceId: value['deviceId'] as String,
        displayName: value['displayName'] as String,
        platform: value['platform'] as String,
        address: address,
        tcpPort: port,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
