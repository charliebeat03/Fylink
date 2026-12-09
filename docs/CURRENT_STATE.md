# Estado actual

Fecha: 2026-12-08

## Estado
Repositorio inicializado. La rama de trabajo `foundation/initial-spec` contiene la primera documentación y recursos visuales. La rama `main` conserva el README inicial. No existe aplicación funcional ni APK/instalador.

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
- Workflow manual/por cambios para generar y publicar artefactos: `.github/workflows/brand-assets.yml`.
- La dirección visual navy/azul/menta es un borrador, pendiente de aprobación y validación en tamaños reales.
- Los PNG/ICO no se han generado ni verificado todavía en este entorno.

## Riesgos
- No hay pruebas de conectividad en equipos reales.
- Multicast puede estar bloqueado.
- Hotspot depende de sistema, hardware y drivers.
- Nombre e icono requieren comprobación de derechos antes de lanzamiento comercial.
- No se ha validado aún el stack propuesto en máquinas objetivo.
- El workflow de exportación está creado, pero todavía no se ha ejecutado.

## Próximo paso
Revisar el sistema de marca y completar la especificación del protocolo/seguridad. Después iniciar los esqueletos Flutter y WPF y las pruebas de interoperabilidad.
