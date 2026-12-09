# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene documentación, marca y los primeros esqueletos Android/Windows. La PR #1 está abierta hacia main. Aún no hay aplicaciones funcionales de transferencia ni paquetes de prueba verificados.

## Implementado en el repositorio
- Android: proyecto Flutter/Dart inicial, pantalla principal de dispositivos y codificador de frames v1.
- Windows: proyecto WPF .NET Framework 4.8, pantalla principal y lector/codificador inicial de frames.
- CI: workflow para análisis/tests Flutter, APK debug y build WPF.
- Protocolo v1 y seguridad documentados.
- Marca SVG, iconos y workflow de exportación PNG/ICO.

## Pendiente / no probado
- El workflow de aplicaciones aún debe ejecutarse y corregirse.
- No existe discovery real, emparejamiento TLS, chat de red ni transferencia de archivos.
- No hay APK ni instalador verificados.
- No se ha validado TLS mutuo/SAS en Android API 26 y Windows 10/.NET 4.8.
- No hay pruebas en equipos reales.
- UI actual es un esqueleto visual, no la experiencia completa.

## Próximo paso
Conseguir builds verdes en CI, completar parser simétrico y después implementar discovery, TLS/pairing y transferencia de una foto en ambas direcciones.
