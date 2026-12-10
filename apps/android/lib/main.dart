// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'src/network/fylink_discovery.dart';
import 'src/network/fylink_network_controller.dart';
import 'src/security/device_identity.dart';
import 'src/security/peer_pin_store.dart';

void main() => runApp(const FylinkApp());

class FylinkApp extends StatelessWidget {
  const FylinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF081321);
    const panel = Color(0xFF122238);
    const blue = Color(0xFF3987FF);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fylink',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: navy,
        colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.dark),
        useMaterial3: true,
        cardTheme: CardThemeData(color: panel, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
        appBarTheme: const AppBarTheme(backgroundColor: navy, foregroundColor: Colors.white),
      ),
      home: const DevicesPage(),
    );
  }
}

class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  static const mint = Color(0xFF56E0C0);
  FylinkNetworkController? _network;
  StreamSubscription<List<FylinkDiscoveredDevice>>? _devicesSubscription;
  StreamSubscription<dynamic>? _sessionsSubscription;
  StreamSubscription<Object>? _errorsSubscription;
  List<FylinkDiscoveredDevice> _devices = const [];
  int _pairedCount = 0;
  bool _starting = false;
  bool _running = false;
  String _status = 'Listo para buscar equipos cercanos';

  @override
  void dispose() {
    unawaited(_devicesSubscription?.cancel());
    unawaited(_sessionsSubscription?.cancel());
    unawaited(_errorsSubscription?.cancel());
    unawaited(_network?.dispose());
    super.dispose();
  }

  Future<void> _toggleDiscovery() async {
    if (_starting) return;
    if (_running) {
      await _network?.stop();
      if (mounted) {
        setState(() {
          _running = false;
          _devices = const [];
          _status = 'Búsqueda detenida';
        });
      }
      return;
    }

    setState(() {
      _starting = true;
      _status = 'Preparando conexión local…';
    });
    FylinkNetworkController? controller;
    try {
      final identity = await DeviceIdentity.loadOrCreate();
      final hostName = Platform.localHostname.trim();
      final deviceName = hostName.isEmpty ? 'Android' : hostName.substring(0, hostName.length > 64 ? 64 : hostName.length);
      controller = FylinkNetworkController(
        identity: identity,
        pinStore: PeerPinStore(),
        displayName: deviceName,
        platform: 'android',
      );
      _devicesSubscription = controller.devices.listen((devices) {
        if (mounted) setState(() => _devices = devices);
      });
      _sessionsSubscription = controller.pairedSessions.listen((_) {
        if (!mounted) return;
        setState(() {
          _pairedCount++;
          _status = 'Dispositivo conectado';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conexión segura establecida.')),
        );
      });
      _errorsSubscription = controller.errors.listen((error) {
        if (!mounted) return;
        setState(() => _status = 'No se pudo completar una conexión');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Conexión no completada: $error')),
        );
      });
      await controller.start(requestConsent: _requestPairingConsent);
      _network = controller;
      if (mounted) {
        setState(() {
          _running = true;
          _status = 'Buscando dispositivos en la red local';
        });
      }
    } catch (error) {
      await controller?.dispose();
      if (mounted) {
        setState(() {
          _status = 'No se pudo iniciar la red local';
          _devices = const [];
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo iniciar Fylink: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<bool> _requestPairingConsent({
    required String displayName,
    required String platform,
    required String sas,
    required bool knownPeer,
  }) async {
    if (!mounted) return false;
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text('¿Conectar con $displayName?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(platform == 'windows' ? 'Computadora Windows' : 'Dispositivo Android'),
            const SizedBox(height: 14),
            const Text('Comprueba que este código también aparece en el otro equipo.'),
            const SizedBox(height: 10),
            Center(child: Text(sas, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 4, color: mint))),
            if (knownPeer) ...[
              const SizedBox(height: 12),
              const Text('Este dispositivo ya estaba emparejado.', style: TextStyle(color: mint)),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Rechazar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Conectar')),
        ],
      ),
    ) ?? false;
  }

  Future<void> _connect(FylinkDiscoveredDevice device) async {
    final network = _network;
    if (network == null) return;
    setState(() => _status = 'Conectando con ${device.displayName}…');
    try {
      await network.connect(device, requestConsent: _requestPairingConsent);
    } catch (error) {
      if (!mounted) return;
      setState(() => _status = 'No se pudo conectar con ${device.displayName}');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo conectar: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.compare_arrows_rounded, color: mint, size: 28),
          SizedBox(width: 9),
          Text('Fylink', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .3)),
        ]),
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.settings_outlined), tooltip: 'Ajustes')],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            const Text('Tu espacio de transferencia', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Conecta tus dispositivos directamente. No necesitas Internet.',
              style: TextStyle(color: Colors.white.withValues(alpha: .68), height: 1.4)),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF174A83), Color(0xFF123A4A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(Icons.wifi_tethering_rounded, color: mint), SizedBox(width: 8), Text('LISTO PARA CONECTAR', style: TextStyle(fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w700))]),
                const SizedBox(height: 12),
                const Text('Comparte archivos sin cables ni nube.', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text('Activa el mismo Wi-Fi o crea un punto de acceso en uno de tus equipos.', style: TextStyle(color: Colors.white70, height: 1.4)),
                const SizedBox(height: 14),
                Text(_status, style: const TextStyle(color: Colors.white, fontSize: 12)),
              ]),
            ),
            const SizedBox(height: 24),
            Row(children: [
              const Expanded(child: Text('Conectar un dispositivo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              Text('${_devices.length} encontrados', style: TextStyle(color: Colors.white.withValues(alpha: .55), fontSize: 12)),
            ]),
            const SizedBox(height: 12),
            if (_devices.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    const Icon(Icons.devices_other_rounded, size: 42, color: mint),
                    const SizedBox(height: 10),
                    const Text('Todavía no hay dispositivos', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text(_running ? 'Mantén el otro equipo conectado al mismo Wi-Fi o hotspot.' : 'Inicia la búsqueda para encontrar equipos cercanos.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .62), height: 1.4)),
                  ]),
                ),
              )
            else
              ..._devices.map((device) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF20364C),
                    child: Icon(device.platform == 'windows' ? Icons.laptop_windows_rounded : Icons.phone_android_rounded, color: mint),
                  ),
                  title: Text(device.displayName, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${device.address.address} · ${device.tcpPort}', style: TextStyle(color: Colors.white.withValues(alpha: .58))),
                  trailing: FilledButton(onPressed: () => _connect(device), child: const Text('Conectar')),
                ),
              )),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _starting ? null : _toggleDiscovery,
                icon: Icon(_running ? Icons.stop_circle_outlined : Icons.search_rounded),
                label: Text(_starting ? 'Iniciando…' : _running ? 'Detener búsqueda' : 'Buscar dispositivos'),
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(onPressed: null, icon: const Icon(Icons.qr_code_scanner_rounded), label: const Text('Conectar mediante código o IP')),
            const SizedBox(height: 22),
            Row(children: [
              const Text('Transferencias', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('$_pairedCount conectadas', style: TextStyle(color: Colors.white.withValues(alpha: .55), fontSize: 12)),
            ]),
            const SizedBox(height: 10),
            Card(child: ListTile(leading: const CircleAvatar(backgroundColor: Color(0xFF20364C), child: Icon(Icons.swap_horiz_rounded, color: mint)), title: Text(_pairedCount == 0 ? 'Todo en calma' : 'Conexión segura activa'), subtitle: Text(_pairedCount == 0 ? 'Tus envíos y archivos recibidos aparecerán aquí.' : 'El emparejamiento terminó. La transferencia de archivos se habilitará en la siguiente etapa.', style: TextStyle(color: Colors.white.withValues(alpha: .6))))),
            const SizedBox(height: 18),
            Text('La búsqueda y el emparejamiento seguro ya están conectados. La transferencia de archivos aún está en desarrollo.', style: TextStyle(color: Colors.white.withValues(alpha: .42), fontSize: 11), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
