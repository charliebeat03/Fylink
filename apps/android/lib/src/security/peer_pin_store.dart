import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// A peer becomes trusted only after both users confirm the same SAS.
class PeerPin {
  const PeerPin({
    required this.deviceId,
    required this.displayName,
    required this.platform,
    required this.fingerprint,
    required this.pairedAt,
  });

  final String deviceId;
  final String displayName;
  final String platform;
  final String fingerprint;
  final DateTime pairedAt;

  static final RegExp deviceIdPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );
  static final RegExp fingerprintPattern = RegExp(r'^sha256:[0-9a-f]{64}$');

  factory PeerPin.fromJson(Map<String, Object?> json) {
    final deviceId = json['deviceId'];
    final displayName = json['displayName'];
    final platform = json['platform'];
    final fingerprint = json['fingerprint'];
    final pairedAt = json['pairedAt'];
    if (deviceId is! String || !deviceIdPattern.hasMatch(deviceId) ||
        displayName is! String || displayName.trim().isEmpty ||
        platform is! String || !{'android', 'windows'}.contains(platform) ||
        fingerprint is! String || !fingerprintPattern.hasMatch(fingerprint) ||
        pairedAt is! String) {
      throw const FormatException('Invalid Fylink peer pin.');
    }
    final date = DateTime.tryParse(pairedAt);
    if (date == null) throw const FormatException('Invalid peer pin date.');
    return PeerPin(
      deviceId: deviceId,
      displayName: displayName,
      platform: platform,
      fingerprint: fingerprint,
      pairedAt: date.toUtc(),
    );
  }

  Map<String, Object?> toJson() => {
    'deviceId': deviceId,
    'displayName': displayName,
    'platform': platform,
    'fingerprint': fingerprint,
    'pairedAt': pairedAt.toUtc().toIso8601String(),
  };
}

/// Stores public peer pins; private keys remain in their own secure entries.
class PeerPinStore {
  PeerPinStore({FlutterSecureStorage storage = const FlutterSecureStorage()}) : _storage = storage;

  static const _storageKey = 'fylink.peer-pins.v1';
  final FlutterSecureStorage _storage;

  Future<List<PeerPin>> list() async {
    final raw = await _storage.read(key: _storageKey);
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) throw const FormatException('Invalid peer pin store.');
    return decoded.map((entry) {
      if (entry is! Map) throw const FormatException('Invalid peer pin entry.');
      return PeerPin.fromJson(Map<String, Object?>.from(entry));
    }).toList(growable: false);
  }

  Future<bool> containsFingerprint(String fingerprint) async =>
      (await list()).any((pin) => pin.fingerprint == fingerprint);

  Future<PeerPin?> findByDeviceId(String deviceId) async {
    for (final pin in await list()) {
      if (pin.deviceId == deviceId) return pin;
    }
    return null;
  }

  Future<void> ensureFingerprintUnchanged({required String deviceId, required String fingerprint}) async {
    final previous = await findByDeviceId(deviceId);
    if (previous != null && previous.fingerprint != fingerprint) {
      throw StateError('Known Fylink device presented a changed certificate.');
    }
  }

  Future<void> saveApprovedPeer(PeerPin peer) async {
    if (!PeerPin.deviceIdPattern.hasMatch(peer.deviceId)) {
      throw ArgumentError.value(peer.deviceId, 'deviceId');
    }
    if (!PeerPin.fingerprintPattern.hasMatch(peer.fingerprint)) {
      throw ArgumentError.value(peer.fingerprint, 'fingerprint');
    }
    final pins = await list();
    final updated = [
      ...pins.where((pin) => pin.fingerprint != peer.fingerprint && pin.deviceId != peer.deviceId),
      peer,
    ];
    await _storage.write(key: _storageKey, value: jsonEncode(updated.map((pin) => pin.toJson()).toList()));
  }

  Future<void> revokeFingerprint(String fingerprint) async {
    final updated = (await list()).where((pin) => pin.fingerprint != fingerprint).toList();
    await _storage.write(key: _storageKey, value: jsonEncode(updated.map((pin) => pin.toJson()).toList()));
  }
}
