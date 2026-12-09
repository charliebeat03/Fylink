# Estado actual

Fecha: 2026-12-08

## Estado
Repositorio inicializado. La rama `foundation/initial-spec` contiene la primera documentación y recursos visuales. La PR #1 está abierta hacia `main`. No existe aplicación funcional ni APK/instalador.

## Confirmado
- Nombre: Fylink.
- Android 8.0+ y Windows 10/11.
- Flutter/Dart en Android; Kotlin para integraciones nativas.
- C# WPF propuesto en Windows.
- Operación LAN/hotspot sin Internet.
- Varios peers, chats locales y transferencias.
- Primer hito: foto en ambas direcciones con progreso y SHA-256.

## Identidad visual
- SVG maestros: `assets/brand/fylink-app-icon.svg`, `fylink-symbol.svg` y `fylink-wordmark.svg`.
- Iconos SVG de interfaz: teléfono, escritorio, Wi-Fi, envío, recepción y archivo.
- Script de exportación PNG/ICO: `tools/generate-brand-assets.py`.
- Workflow: `.github/workflows/brand-assets.yml`.
- **Primera ejecución del workflow completada correctamente** (run 48214275142).
- Artefacto `fylink-brand-assets` generado: PNG 1024/512/256/192/144/96/72/48/32, símbolos transparentes y `fylink.ico` multirresolución.
- Artefacto descargable desde GitHub Actions; expira el 2027-01-08.
- La dirección visual navy/azul/menta es un borrador, pendiente de aprobación en tamaños reales y máscaras de launcher.

## Riesgos
- No hay pruebas de conectividad en equipos reales.
- Multicast puede estar bloqueado.
- Hotspot depende de sistema, hardware y drivers.
- Nombre e icono requieren comprobación de derechos antes de lanzamiento comercial.
- No se ha validado aún el stack propuesto en máquinas objetivo.

## Próximo paso
Revisar y aprobar la propuesta de marca, completar la especificación del protocolo/seguridad y comenzar los esqueletos Flutter y WPF.
