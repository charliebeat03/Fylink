import 'dart:async';
import 'dart:io';

import '../security/pairing_approval.dart';
import '../security/pairing_session_coordinator.dart';
import '../security/device_identity.dart';
import '../security/peer_pin_store.dart';
import 'fylink_discovery.dart';
import 'fylink_frame_stream.dart';
import 'fylink_transfer_session.dart';
import 'fylink_tls_transport.dart';

enum FylinkConnectionDirection { incoming, outgoing }

class FylinkPairedSession {
  FylinkPairedSession({
    required this.socket,
    required this.gate,
    required this.reader,
    required this.writer,
    required this.deviceName,
    required this.platform,
    required this.direction,
    required void Function(SecureSocket socket) onClosed,
  }) : _onClosed = onClosed;

  final SecureSocket socket;
  final PairingSessionGate gate;
  final FylinkFrameStreamReader reader;
  final FylinkFrameStreamWriter writer;
  late final FylinkTransferSession transfer = FylinkTransferSession(socket: socket, reader: reader, writer: writer, gate: gate);
  final String deviceName;
  final String platform;
  final FylinkConnectionDirection direction;
  final void Function(SecureSocket socket) _onClosed;

  bool _closed = false;

  void close() {
    if (_closed) return;
    _closed = true;
    unawaited(reader.close());
    socket.destroy();
    _onClosed(socket);
  }
}

/// Owns LAN discovery, the TLS listener and the v1 pairing coordinators.
/// UDP advertisements are only hints; every connection is authenticated by
/// the application-level certificate proof and SAS exchange.
class FylinkNetworkController {
  FylinkNetworkController({
    required this.identity,
    required this.pinStore,
    required this.displayName,
    required this.platform,
  }) {
    if (displayName.trim().isEmpty || displayName.length > 64 ||
        (platform != 'android' && platform != 'windows')) {
      throw ArgumentError('Invalid Fylink local device metadata.');
    }
  }

  final DeviceIdentity identity;
  final PeerPinStore pinStore;
  final String displayName;
  final String platform;

  final _devices = <String, _SeenDevice>{};
  final _sockets = <SecureSocket>{};
  final _sessions = <FylinkPairedSession>{};
  final _deviceEvents = StreamController<List<FylinkDiscoveredDevice>>.broadcast();
  final _sessionEvents = StreamController<FylinkPairedSession>.broadcast();
  final _errors = StreamController<Object>.broadcast();

  SecureServerSocket? _server;
  FylinkDiscovery? _discovery;
  StreamSubscription<SecureSocket>? _acceptSubscription;
  StreamSubscription<FylinkDiscoveredDevice>? _discoverySubscription;
  Timer? _announceTimer;
  PairingConsent? _consent;
  bool _started = false;
  bool _disposed = false;

  Stream<List<FylinkDiscoveredDevice>> get devices => _deviceEvents.stream;
  Stream<FylinkPairedSession> get pairedSessions => _sessionEvents.stream;
  Stream<Object> get errors => _errors.stream;
  bool get isStarted => _started;

  Future<void> start({required PairingConsent requestConsent}) async {
    _ensureNotDisposed();
    if (_started) return;
    _consent = requestConsent;
    try {
      _server = await FylinkTlsTransport.listen(identity: identity);
      _discovery = await FylinkDiscovery.start(
        displayName: displayName,
        tcpPort: _server!.port,
        deviceId: identity.deviceId,
        platform: platform,
      );
      _started = true;
      _acceptSubscription = _server!.listen(
        (socket) => unawaited(_handleIncoming(socket)),
        onError: (Object error, StackTrace stack) => _errors.add(error),
      );
      _discoverySubscription = _discovery!.devices.listen(
        _rememberDevice,
        onError: (Object error, StackTrace stack) => _errors.add(error),
      );
      _discovery!.announce();
      _announceTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        try {
          _discovery?.announce();
          _removeExpiredDevices();
        } catch (error) {
          _errors.add(error);
        }
      });
      _publishDevices();
    } catch (_) {
      await stop();
      rethrow;
    }
  }

  Future<FylinkPairedSession> connect(
    FylinkDiscoveredDevice device, {
    PairingConsent? requestConsent,
  }) async {
    _ensureRunning();
    late final SecureSocket socket;
    try {
      socket = await FylinkTlsTransport.connect(
        address: device.address,
        port: device.tcpPort,
        // TLS is provisional here. PairingSessionCoordinator immediately binds
        // this exact peer certificate to hello and verifies proof of possession.
        validatePeer: (_) => true,
      );
    } catch (error) {
      throw FylinkConnectionException('tcp_tls', error);
    }
    _sockets.add(socket);
    try {
      final coordinator = _coordinator();
      FylinkPairedSession? pairedSession;
      await coordinator.join(
        socket: socket,
        requestConsent: requestConsent ?? _requiredConsent(),
        onPaired: (gate, reader, writer) {
          pairedSession = FylinkPairedSession(socket: socket, gate: gate, reader: reader, writer: writer, deviceName: device.displayName, platform: device.platform, direction: FylinkConnectionDirection.outgoing, onClosed: _onSessionClosed);
        },
      );
      final session = pairedSession ?? (throw StateError('Pairing callback did not retain the session.'));
      _sessions.add(session);
      _sessionEvents.add(session);
      return session;
    } catch (error) {
      _sockets.remove(socket);
      socket.destroy();
      throw FylinkConnectionException('pairing', error);
    }
  }

  Future<void> _handleIncoming(SecureSocket socket) async {
    if (!_started || _disposed) {
      socket.destroy();
      return;
    }
    _sockets.add(socket);
    String peerName = 'Dispositivo cercano';
    String peerPlatform = 'windows';
    try {
      FylinkPairedSession? pairedSession;
      await _coordinator().host(
        socket: socket,
        tcpPort: _server!.port,
        onPaired: (gate, reader, writer) {
          pairedSession = FylinkPairedSession(socket: socket, gate: gate, reader: reader, writer: writer, deviceName: peerName, platform: peerPlatform, direction: FylinkConnectionDirection.incoming, onClosed: _onSessionClosed);
        },
        requestConsent: ({
          required String displayName,
          required String platform,
          required String sas,
          required bool knownPeer,
        }) async {
          peerName = displayName;
          peerPlatform = platform;
          return _requiredConsent()(
            displayName: displayName,
            platform: platform,
            sas: sas,
            knownPeer: knownPeer,
          );
        },
      );
      final session = pairedSession ?? (throw StateError('Pairing callback did not retain the session.'));
      _sessions.add(session);
      _sessionEvents.add(session);
    } catch (error) {
      _sockets.remove(socket);
      socket.destroy();
      if (!_disposed) _errors.add(FylinkConnectionException('pairing', error));
    }
  }

  PairingSessionCoordinator _coordinator() => PairingSessionCoordinator(
    identity: identity,
    pinStore: pinStore,
    displayName: displayName,
    platform: platform,
  );

  PairingConsent _requiredConsent() {
    final consent = _consent;
    if (consent == null) throw StateError('Pairing consent handler is not configured.');
    return consent;
  }

  void _onSessionClosed(SecureSocket socket) {
    _sockets.remove(socket);
    _sessions.removeWhere((session) => identical(session.socket, socket));
  }

  void _rememberDevice(FylinkDiscoveredDevice device) {
    if (_disposed || device.deviceId == identity.deviceId) return;
    _devices[device.deviceId] = _SeenDevice(device, DateTime.now());
    _publishDevices();
  }

  void _removeExpiredDevices() {
    final now = DateTime.now();
    _devices.removeWhere((_, seen) => now.difference(seen.lastSeen) > const Duration(seconds: 8));
    _publishDevices();
  }

  void _publishDevices() {
    final result = _devices.values.map((seen) => seen.device).toList()
      ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
    if (!_deviceEvents.isClosed) _deviceEvents.add(List.unmodifiable(result));
  }

  Future<void> stop() async {
    _announceTimer?.cancel();
    _announceTimer = null;
    await _acceptSubscription?.cancel();
    _acceptSubscription = null;
    await _discoverySubscription?.cancel();
    _discoverySubscription = null;
    _discovery?.close();
    _discovery = null;
    await _server?.close();
    _server = null;
    for (final session in _sessions.toList()) {
      session.close();
    }
    _sessions.clear();
    for (final socket in _sockets.toList()) {
      socket.destroy();
    }
    _sockets.clear();
    _devices.clear();
    _publishDevices();
    _started = false;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _deviceEvents.close();
    await _sessionEvents.close();
    await _errors.close();
  }

  void _ensureRunning() {
    _ensureNotDisposed();
    if (!_started) throw StateError('Fylink network controller is not started.');
  }

  void _ensureNotDisposed() {
    if (_disposed) throw StateError('Fylink network controller is disposed.');
  }
}

class _SeenDevice {
  const _SeenDevice(this.device, this.lastSeen);
  final FylinkDiscoveredDevice device;
  final DateTime lastSeen;
}

class FylinkConnectionException implements Exception {
  const FylinkConnectionException(this.stage, this.cause);
  final String stage;
  final Object cause;
  @override
  String toString() => 'FylinkConnectionException($stage): $cause';
}
