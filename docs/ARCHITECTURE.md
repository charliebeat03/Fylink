# Arquitectura propuesta

## Modelo
Peer-to-peer local. Cada instalación puede aceptar y originar conexiones. No hay backend remoto obligatorio.

## Capas
1. Presentación: Flutter en Android; WPF en Windows.
2. Aplicación: casos de uso, sesiones, chats y cola.
3. Dominio: dispositivos, emparejamiento, mensajes y transferencias.
4. Transporte: TCP para sesiones y datos; UDP/mDNS para descubrimiento cuando sea posible.
5. Persistencia: SQLite local.
6. Adaptadores: permisos, almacenamiento, hotspot, notificaciones y ciclo de vida.

## Android
Flutter/Dart para UI y lógica. Kotlin Platform Channels para APIs nativas que Flutter no exponga suficientemente, especialmente capacidades de hotspot y permisos/red. Respetar restricciones de procesos y transferencias en segundo plano.

## Windows
C# WPF. Evaluar .NET Framework 4.8 por compatibilidad con Windows 10/11 y .NET Standard 2.0 para contratos/librerías compartidas donde convenga. Investigar WinRT interop para hotspot, siempre con fallback manual.

## Red
- Descubrimiento UDP/mDNS, sujeto a la topología y políticas de red.
- Conexión TCP directa.
- QR/código e IP manual como fallback.
- Mensajes de control JSON con framing explícito y versión.
- Transferencia por streaming en bloques a un archivo temporal.

## Persistencia
SQLite local para identidad, peers, sesiones, mensajes, transferencias y preferencias.

## Riesgos
Hotspots pueden aislar clientes; multicast puede estar bloqueado; APIs de tethering dependen de versión, fabricante, drivers y permisos. No acoplar la lógica a un único mecanismo de discovery.
