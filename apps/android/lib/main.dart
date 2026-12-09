// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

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

class DevicesPage extends StatelessWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    const mint = Color(0xFF56E0C0);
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
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Icon(Icons.wifi_tethering_rounded, color: mint), SizedBox(width: 8), Text('LISTO PARA CONECTAR', style: TextStyle(fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w700))]),
                SizedBox(height: 12),
                Text('Comparte archivos sin cables ni nube.', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                SizedBox(height: 6),
                Text('Activa el mismo Wi-Fi o crea un punto de acceso en uno de tus equipos.', style: TextStyle(color: Colors.white70, height: 1.4)),
              ]),
            ),
            const SizedBox(height: 24),
            const Text('Conectar un dispositivo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  const Icon(Icons.devices_other_rounded, size: 42, color: mint),
                  const SizedBox(height: 10),
                  const Text('Todavía no hay dispositivos', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 5),
                  Text('Cuando el descubrimiento esté activo, los equipos cercanos aparecerán aquí.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .62), height: 1.4)),
                  const SizedBox(height: 14),
                  SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: null, icon: const Icon(Icons.search_rounded), label: const Text('Buscar dispositivos'))),
                ]),
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(onPressed: null, icon: const Icon(Icons.qr_code_scanner_rounded), label: const Text('Conectar mediante código o IP')),
            const SizedBox(height: 22),
            Row(children: [
              const Text('Transferencias', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('0 activas', style: TextStyle(color: Colors.white.withValues(alpha: .55), fontSize: 12)),
            ]),
            const SizedBox(height: 10),
            Card(child: ListTile(leading: const CircleAvatar(backgroundColor: Color(0xFF20364C), child: Icon(Icons.swap_horiz_rounded, color: mint)), title: const Text('Todo en calma'), subtitle: Text('Tus envíos y archivos recibidos aparecerán aquí.', style: TextStyle(color: Colors.white.withValues(alpha: .6))))),
            const SizedBox(height: 18),
            Text('Versión inicial de interfaz. La conexión y las transferencias se habilitarán en las siguientes etapas.', style: TextStyle(color: Colors.white.withValues(alpha: .42), fontSize: 11), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
