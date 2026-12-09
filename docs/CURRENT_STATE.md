# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene documentación, marca y esqueletos Android/Windows. La PR #1 sigue abierta hacia main. Aún no hay aplicaciones funcionales de transferencia ni paquetes de prueba verificados.

## Implementado
- Android: Flutter/Dart, pantalla principal y codec JSON/binario v1.
- Windows: WPF .NET Framework 4.8, pantalla principal y codec con lectura exacta, escritura y validación JSON.
- Vectores byte-exactos compartidos para JSON y chunks binarios.
- Tests Flutter para framing JSON, binario y mensajes inválidos.
- CI para análisis/tests Flutter, APK debug y build WPF.
- Protocolo v1 y modelo de seguridad documentados.
- Marca SVG, iconos y workflow PNG/ICO.

## Validación
- Build WPF completado correctamente en CI con el codec actual.
- El análisis/tests/build Android siguen pendientes de confirmación. Las ejecuciones previas detectaron errores de plantilla Flutter y del analizador; se corrigieron y se está repitiendo la validación.
- No existe discovery real, emparejamiento TLS, chat de red ni transferencia de archivos.
- No hay APK ni instalador verificados.
- TLS mutuo/SAS no está validado en Android API 26 y Windows 10/.NET 4.8.
- No hay pruebas en equipos reales.
- Las pantallas son esqueletos visuales, no la experiencia completa.

## Próximo paso
Cerrar CI verde en ambas plataformas y después implementar identidad/certificados, discovery, emparejamiento y transferencia de una foto en ambas direcciones con SHA-256.
