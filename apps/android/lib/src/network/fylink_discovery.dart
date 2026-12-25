import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// UDP discovery is untrusted metadata only. It never authenticates a peer.
class FylinkDiscovery {
  FylinkDiscovery._(this._socket, this.deviceId, this.displayName, this.tcpPort, this.platform);

  static const int discoveryPort = 43822;
  static const int maxDatagramBytes = 1200;
  static const String magic = 'FYLINK1\n';
  static final RegExp _uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');

  final RawDatagramSocket _socket;
  final String deviceId;
  final String displayName;
  final int tcpPort;
  final String platform;

  static Future<FylinkDiscovery> start({
    required String displayName,
    required int tcpPort,
    required String deviceId,
    required String platform,
    InternetAddress? bindAddress,
  }) async {
    if (displayName.trim().isEmpty || displayName.length > 64 ||
        tcpPort < 1 || tcpPort > 65535 || !_uuid.hasMatch(deviceId) ||
        (platform != 'android' && platform != 'windows')) {
      throw ArgumentError('Invalid Fylink discovery identity or TCP port.');
    }
    final socket = await RawDatagramSocket.bind(
      bindAddress ?? InternetAddress.anyIPv4,
      discoveryPort,
      reuseAddress: true,
      reusePort: true,
    );
    socket.broadcastEnabled = true;
    return FylinkDiscovery._(socket, deviceId, displayName.trim(), tcpPort, platform);
  }

  Uint8List createAnnouncement() {
    final random = Random.secure();
    final body = <String, Object>{
      'deviceId': deviceId,
      'displayName': displayName,
      'platform': platform,
      'tcpPort': tcpPort,
      'protocolMin': 1,
      'protocolMax': 1,
      'nonce': base64Url.encode(List<int>.generate(16, (_) => random.nextInt(256))).replaceAll('=', ''),
    };
    final bytes = Uint8List.fromList(utf8.encode(magic + jsonEncode(body)));
    if (bytes.length > maxDatagramBytes) throw StateError('Fylink discovery datagram exceeds 1200 bytes.');
    return bytes;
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
    if (bytes.length > FylinkDiscovery.maxDatagramBytes) {
      return null;
    }
    try {
      final text = utf8.decode(bytes, allowMalformed: false);
      if (!text.startsWith(FylinkDiscovery.magic)) {
        return null;
      }
      final value = jsonDecode(text.substring(FylinkDiscovery.magic.length));
      if (value is! Map<String, dynamic> ||
          value['deviceId'] is! String || value['displayName'] is! String ||
          value['platform'] is! String || value['tcpPort'] is! int ||
          value['protocolMin'] is! int || value['protocolMax'] is! int ||
          value['nonce'] is! String) {
        return null;
      }
      final id = value['deviceId'] as String;
      final name = value['displayName'] as String;
      final platform = value['platform'] as String;
      final nonce = value['nonce'] as String;
      final port = value['tcpPort'] as int;
      if (!FylinkDiscovery._uuid.hasMatch(id) || name.trim().isEmpty || name.length > 64 ||
          (platform != 'android' && platform != 'windows') || nonce.length < 16 ||
          port < 1 || port > 65535 || (value['protocolMin'] as int) > 1 ||
          (value['protocolMax'] as int) < 1) {
        return null;
      }
      return FylinkDiscoveredDevice(
        deviceId: id, displayName: name, platform: platform, address: address, tcpPort: port,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
