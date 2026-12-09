# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene la base documental y visual. La PR #1 está abierta hacia main. La aplicación todavía no está implementada: no hay APK, instalador ni pruebas de conectividad reales.

## Confirmado
- Nombre Fylink.
- Android 8.0+ y Windows 10/11.
- Flutter/Dart en Android; Kotlin para integraciones nativas.
- C# WPF en Windows, con .NET Framework 4.8 como baseline propuesto.
- Operación LAN/hotspot sin Internet.
- Varios peers, chats locales y transferencias.
- Primer hito: foto en ambas direcciones con progreso y SHA-256.
- Protocolo v1 especificado: TCP/TLS, framing binario, JSON de control, streaming y límites.
- Seguridad v1 especificada: TLS mutuo, comparación SAS, pinning y aceptación explícita.
- Discovery UDP mínimo; mDNS opcional y QR/IP fallback.

## Identidad visual
- SVG maestros de icono, símbolo y wordmark en assets/brand.
- Iconos SVG iniciales de interfaz para teléfono, escritorio, Wi-Fi, envío, recepción y archivo.
- Script de exportación PNG/ICO y workflow de GitHub Actions.
- Workflow de marca ejecutado correctamente (run 48214275142).
- Artefacto fylink-brand-assets generado con 16 archivos, PNGs multirresolución, símbolos transparentes e ICO Windows.
- Dirección navy/azul/menta sigue siendo borrador, pendiente de aprobación y pruebas de launcher.

## Validación técnica
- No hay código de aplicación ni compilaciones.
- No se ha validado TLS mutuo/SAS entre Android API 26 y Windows .NET Framework 4.8.
- No hay pruebas de conectividad en equipos reales.
- Protocolo especificado, aún sin implementación interoperable.
- Multicast y hotspot dependen de sistema, hardware, drivers y aislamiento de clientes.

## Próximo paso
Crear soluciones Flutter y WPF, implementar framing/serialización con vectores compartidos y después validar TLS y pairing.
