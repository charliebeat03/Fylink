# Registro de decisiones

| ID | Decisión | Estado | Notas |
|---|---|---|---|
| D-001 | Nombre Fylink | Confirmada | Elegido por el usuario; revisar derechos antes de comercializar. |
| D-002 | Android API 26+ | Confirmada | Android 8.0 mínimo. |
| D-003 | Windows 10/11 | Confirmada | Windows 10 1809+ pendiente de pruebas. |
| D-004 | Flutter/Dart Android | Confirmada | Kotlin para adaptaciones nativas. |
| D-005 | C# WPF Windows | Propuesta | .NET Framework 4.8 por compatibilidad; validar. |
| D-006 | Operación P2P offline | Confirmada | Sin backend remoto. |
| D-007 | Chat local por dispositivo | Confirmada | Mensajes y transferencias en vista conversacional. |
| D-008 | TCP para control/datos | Confirmada | TLS 1.2 mínimo y framing length-prefixed v1. |
| D-009 | UDP discovery | Confirmada | mDNS opcional; QR/código/IP como fallback. |
| D-010 | SHA-256 | Confirmada | Hash completo antes de publicar. |
| D-011 | SQLite local | Propuesta | Historial y preferencias. |
| D-012 | Certificado local + TLS mutuo + SAS | Diseño v1 | Pinning tras confirmación visual; validar interoperabilidad. |
| D-013 | Identidad visual navy/azul/menta con superficies Liquid Glass | En integración | SVG maestros conectados a iconos Android/Windows; revisión visual final pendiente. |
| D-014 | Límite de frame de control 1 MiB | Confirmada | Chunk binario 256 KiB. |
| D-015 | Reanudación fuera del MVP | Confirmada | Diseñar offsets, no implementarlos aún. |

## MVP de transferencia en UI
- La primera versión permite una operación de transferencia por sesión a la vez y un archivo por acción. El usuario elige explícitamente Enviar o Recibir en el dispositivo correspondiente; esto evita dos lectores compitiendo por el mismo stream TCP.
- El receptor confirma cada archivo y elige la carpeta de destino antes de que el emisor comience a transmitir.
- La cancelación no se expone en la UI hasta implementar un intercambio de cancelación que mantenga sincronizados ambos extremos.