// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';

import 'src/network/fylink_discovery.dart';
import 'src/network/fylink_network_controller.dart';
import 'src/network/fylink_transfer_protocol.dart';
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
        cardTheme: CardThemeData(color: panel.withValues(alpha: .88), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0x334C7899)))),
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
  final List<FylinkPairedSession> _pairedSessions = [];
  final Set<FylinkPairedSession> _busySessions = {};
  final TextEditingController _manualHostController = TextEditingController();
  final TextEditingController _manualPortController = TextEditingController(text: '43821');
  String _transferStatus = 'Aún no hay transferencias';
  double? _transferProgress;
  int get _pairedCount => _pairedSessions.length;
  bool _starting = false;
  bool _running = false;
  String _status = 'Listo para buscar equipos cercanos';

  @override
  void dispose() {
    unawaited(_devicesSubscription?.cancel());
    unawaited(_sessionsSubscription?.cancel());
    unawaited(_errorsSubscription?.cancel());
    unawaited(_network?.dispose());
    _manualHostController.dispose();
    _manualPortController.dispose();
    super.dispose();
  }

  Future<void> _toggleDiscovery() async {
    if (_starting) return;
    if (_running) {
      await _network?.dispose();
      _network = null;
      if (mounted) {
        setState(() {
          _running = false;
          _devices = const [];
          _pairedSessions.clear();
          _busySessions.clear();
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
      _sessionsSubscription = controller.pairedSessions.listen((session) {
        if (!mounted) return;
        setState(() {
          _pairedSessions.add(session);
          _status = 'Dispositivo conectado';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conexión segura establecida. Ya puedes enviar o recibir archivos.')),
        );
      });
      _errorsSubscription = controller.errors.listen((error) {
        if (!mounted) return;
        setState(() => _status = 'No se pudo completar una conexión');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_connectionErrorText(error))),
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
      final details = _connectionErrorText(error);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('No se pudo conectar'),
          content: SingleChildScrollView(
            child: SelectableText(details),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: details));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Diagnóstico copiado.')),
                  );
                }
              },
              child: const Text('Copiar diagnóstico'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
    }
  }

  String _connectionErrorText(Object error) {
    if (error is FylinkConnectionException) {
      final detail = error.cause.toString();
      if (error.stage == 'tcp_tls') return 'ETAPA: TCP/TLS\\nEl equipo aparece, pero no se pudo abrir la conexión segura.\\n\\nRevisa el firewall de Windows (TCP 43821), que ambos estén en la misma red Wi-Fi y que el hotspot no tenga aislamiento de clientes.\\n\\nERROR TÉCNICO: $detail';
      return 'ETAPA: EMPAREJAMIENTO\\nEl canal TCP/TLS se abrió, pero falló el intercambio de identidad o la aprobación. Acepta la solicitud en ambos equipos y comprueba que los códigos coincidan.\\n\\nERROR TÉCNICO: $detail';
    }
    if (error is SocketException) return 'ETAPA: TCP\\nNo se pudo alcanzar el otro equipo. Comprueba su IP, puerto 43821 y firewall.\\n\\nERROR TÉCNICO: $error';
    if (error is HandshakeException) return 'ETAPA: TLS\\nNo se pudo completar el cifrado TLS. Comprueba que ambas aplicaciones estén actualizadas.\\n\\nERROR TÉCNICO: $error';
    if (error is TimeoutException) return 'ETAPA: TIMEOUT\\nLa conexión agotó el tiempo de espera. Comprueba Wi-Fi, hotspot y firewall.\\n\\nERROR TÉCNICO: $error';
    return 'No se pudo completar la conexión. Detalle técnico: $error';
  }

  Future<void> _connectManual() async {
    final host = _manualHostController.text.trim();
    final port = int.tryParse(_manualPortController.text.trim());
    final address = InternetAddress.tryParse(host);
    if (address == null || port == null || port < 1 || port > 65535) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Introduce una dirección IP y un puerto válidos.')));
      return;
    }
    final device = FylinkDiscoveredDevice(deviceId: '00000000-0000-4000-8000-000000000001', displayName: host, platform: 'windows', address: address, tcpPort: port);
    await _connect(device);
  }

  Future<bool> _requestIncomingFileConsent(TransferOffer offer) async {
    if (!mounted) return false;
    return await showDialog<bool>(context: context, barrierDismissible: false, builder: (dialogContext) => AlertDialog(
      title: const Text('Archivo entrante'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(offer.fileName, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('${(offer.size / 1024 / 1024).toStringAsFixed(2)} MB · ${offer.mimeType}'),
        const SizedBox(height: 12),
        const Text('¿Deseas recibir este archivo en tu dispositivo?'),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Rechazar')), FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Aceptar'))],
    )) ?? false;
  }

  Future<void> _sendFiles(FylinkPairedSession session) async {
    if (_busySessions.contains(session)) return;
    final selection = await FilePicker.platform.pickFiles(allowMultiple: false, withData: false);
    if (!mounted || selection == null || selection.files.isEmpty) return;
    final files = selection.files.where((file) => file.path != null).toList();
    if (files.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo acceder a los archivos seleccionados.'))); return; }
    setState(() { _busySessions.add(session); _transferProgress = 0; _transferStatus = 'Preparando envío…'; });
    try {
      for (final picked in files) {
        final outcome = await session.transfer.sendFile(File(picked.path!), onProgress: (sent, total) {
          if (!mounted) return;
          setState(() { _transferProgress = total == 0 ? 1 : sent / total; _transferStatus = 'Enviando ${picked.name}: ${(sent / 1048576).toStringAsFixed(2)} / ${(total / 1048576).toStringAsFixed(2)} MB'; });
        });
        if (outcome.status != 'completed') throw StateError('La transferencia terminó con estado: ${outcome.status}');
      }
      if (mounted) setState(() { _transferProgress = 1; _transferStatus = 'Envío completado'; });
    } catch (error) { if (mounted) setState(() => _transferStatus = 'Error al enviar: $error'); }
    finally { if (mounted) setState(() => _busySessions.remove(session)); }
  }

  Future<void> _receiveFile(FylinkPairedSession session) async {
    if (_busySessions.contains(session)) return;
    setState(() { _busySessions.add(session); _transferProgress = null; _transferStatus = 'Esperando un archivo…'; });
    try {
      final outcome = await session.transfer.receiveFile(
        destination: Directory.systemTemp,
        approve: _requestIncomingFileConsent,
        chooseDestination: (offer) async {
          final path = await FilePicker.platform.getDirectoryPath(dialogTitle: 'Selecciona dónde guardar ${offer.fileName}');
          return path == null ? null : Directory(path);
        },
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() { _transferProgress = total == 0 ? 1 : received / total; _transferStatus = 'Recibiendo: ${(received / 1048576).toStringAsFixed(2)} / ${(total / 1048576).toStringAsFixed(2)} MB'; });
        },
      );
      if (mounted) setState(() { _transferProgress = outcome.status == 'completed' ? 1 : null; _transferStatus = outcome.status == 'completed' ? 'Archivo guardado: ${outcome.filePath}' : 'Recepción: ${outcome.status}'; });
    } catch (error) { if (mounted) setState(() => _transferStatus = 'Error al recibir: $error'); }
    finally { if (mounted) setState(() => _busySessions.remove(session)); }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Image.asset('assets/brand/fylink-48.png', width: 30, height: 30, fit: BoxFit.contain),
          const SizedBox(width: 9),
          const Text('Fylink', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .3)),
        ]),
        actions: [IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SettingsPage(networkRunning: _running, discoveredCount: _devices.length, pairedCount: _pairedCount))), icon: const Icon(Icons.settings_outlined), tooltip: 'Ajustes')],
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
            Row(children: [
              Expanded(child: TextField(controller: _manualHostController, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'IP del otro equipo', hintText: '192.168.1.10'))),
              const SizedBox(width: 10),
              SizedBox(width: 88, child: TextField(controller: _manualPortController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Puerto'))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _running ? _connectManual : null, icon: const Icon(Icons.link), tooltip: 'Conectar por IP'),
            ]),
            const SizedBox(height: 22),
            Row(children: [
              const Text('Transferencias', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('$_pairedCount conectadas', style: TextStyle(color: Colors.white.withValues(alpha: .55), fontSize: 12)),
            ]),
            const SizedBox(height: 10),
            if (_pairedSessions.isEmpty)
              Card(child: ListTile(leading: const CircleAvatar(backgroundColor: Color(0xFF20364C), child: Icon(Icons.swap_horiz_rounded, color: mint)), title: const Text('Sin conexiones activas'), subtitle: Text('Empareja otro equipo para comenzar a transferir.', style: TextStyle(color: Colors.white.withValues(alpha: .6)))))
            else
              ..._pairedSessions.map((session) {
                final busy = _busySessions.contains(session);
                return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [const Icon(Icons.verified_user_rounded, color: mint), const SizedBox(width: 8), Expanded(child: Text(session.deviceName, style: const TextStyle(fontWeight: FontWeight.w700))), const Text('SEGURO', style: TextStyle(color: mint, fontSize: 10, fontWeight: FontWeight.w800))]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: FilledButton.icon(onPressed: busy ? null : () => _sendFiles(session), icon: const Icon(Icons.upload_rounded), label: const Text('Enviar'))),
                    const SizedBox(width: 10),
                    Expanded(child: OutlinedButton.icon(onPressed: busy ? null : () => _receiveFile(session), icon: const Icon(Icons.download_rounded), label: const Text('Recibir'))),
                  ]),
                  if (busy) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator()),
                ])));
              }),
            const SizedBox(height: 12),
            Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Actividad', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(_transferStatus, style: TextStyle(color: Colors.white.withValues(alpha: .7), fontSize: 12)),
              if (_transferProgress != null) ...[const SizedBox(height: 8), LinearProgressIndicator(value: _transferProgress)],
            ]))),
            const SizedBox(height: 18),
            Text('Los archivos viajan directamente por la conexión local y se verifican antes de guardarse.', style: TextStyle(color: Colors.white.withValues(alpha: .42), fontSize: 11), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.networkRunning, required this.discoveredCount, required this.pairedCount});
  final bool networkRunning;
  final int discoveredCount;
  final int pairedCount;

  Future<void> _showDiagnostics(BuildContext context) async {
    String details;
    try {
      final interfaces = await NetworkInterface.list(includeLoopback: false, type: InternetAddressType.IPv4);
      final addresses = <String>[];
      for (final interface in interfaces) {
        for (final address in interface.addresses) {
          addresses.add('${interface.name}: ${address.address}');
        }
      }
      details = addresses.isEmpty ? 'Android no informó direcciones IPv4 activas.' : addresses.join('\n');
    } catch (error) { details = 'No se pudieron consultar las interfaces: $error'; }
    if (!context.mounted) return;
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Diagnóstico de red'),
      content: SingleChildScrollView(child: Text('Listener: ${networkRunning ? 'Activo' : 'Detenido'}\nDispositivos: $discoveredCount\nSesiones: $pairedCount\nTCP: 43821 · UDP: 43822\n\nDirecciones locales:\n$details')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cerrar'))],
    ));
  }

  Future<void> _showConnectionGuide(BuildContext context) async {
    await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Si se encuentran, pero no conectan'),
      content: const SingleChildScrollView(child: Text('1. Conecta ambos equipos a la misma Wi-Fi o hotspot.\n\n2. Permite Fylink en el Firewall de Windows para redes privadas.\n\n3. Si el aviso no aparece, permite TCP 43821 y UDP 43822.\n\n4. Desactiva VPN, redes de invitados o aislamiento de clientes.\n\n5. Reinicia la búsqueda en ambos equipos.\n\n6. Acepta solo si el código de seis cifras coincide.')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Entendido'))],
    ));
  }

  @override
  Widget build(BuildContext context) {
    const mint = Color(0xFF56E0C0);
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('Tu Fylink', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Preferencias y herramientas para tu red local.', style: TextStyle(color: Colors.white.withValues(alpha: .65))),
        const SizedBox(height: 20),
        Card(child: ListTile(leading: const Icon(Icons.devices_rounded, color: mint), title: const Text('Estado de la conexión'), subtitle: Text(networkRunning ? 'Búsqueda activa · $discoveredCount dispositivos · $pairedCount vinculados' : 'La búsqueda está detenida'))),
        Card(child: ListTile(leading: const Icon(Icons.network_check_rounded, color: mint), title: const Text('Diagnóstico de red'), subtitle: const Text('Ver IP local, puertos y estado del descubrimiento'), trailing: const Icon(Icons.chevron_right), onTap: () => _showDiagnostics(context))),
        Card(child: ListTile(leading: const Icon(Icons.help_outline_rounded, color: mint), title: const Text('Solucionar problemas de conexión'), subtitle: const Text('Firewall, Wi-Fi, hotspot y dispositivos que no conectan'), trailing: const Icon(Icons.chevron_right), onTap: () => _showConnectionGuide(context))),
        const SizedBox(height: 20),
        const Center(child: Text('Fylink · Transferencia local privada', style: TextStyle(color: Colors.white54))),
        const Center(child: Text('Android 8.0 o superior · Protocolo v1', style: TextStyle(color: Colors.white38, fontSize: 11))),
      ]),
    );
  }
}
