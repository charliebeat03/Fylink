# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene documentación, marca y esqueletos de ambas aplicaciones. La PR #1 sigue abierta hacia main. Todavía no existe una versión de prueba funcional de transferencia entre dispositivos.

## Implementado
- Android Flutter: pantalla inicial, codec de frames JSON/binarios, identidad RSA persistente y SAS.
- Android: transporte TCP/TLS y descubrimiento UDP broadcast con validación de anuncios.
- Windows WPF .NET Framework 4.8: codec de frames, identidad RSA DPAPI, SAS, transporte TCP/TLS 1.2 y descubrimiento UDP broadcast.
- Vectores byte-exactos compartidos para framing y SAS.
- Tests Flutter de framing, SAS y validación de anuncios.
- CI workflow 48221060961: Android analyze, tests, APK debug y artifact upload; Windows build y artifact upload, todo exitoso.

## Límites y pendientes
- El descubrimiento UDP es best-effort en la LAN; no autentica peers. El aislamiento Wi-Fi, firewall y multicast/broadcast pueden impedirlo.
- Falta integrar los servicios en la interfaz y agregar fallback manual IP:puerto/QR.
- Falta handshake de aplicación, validación criptográfica del certificado TLS observado, SAS de ambos lados y pin store persistente.
- Falta chat de red y transferencia de archivos real con streaming, progreso y SHA-256.
- No se han realizado pruebas en Android/Windows físicos ni transferencias cruzadas.
- La app no está lista para pruebas de usuario.

## Siguiente etapa
Integrar listener, discovery y lista de dispositivos en la UI; implementar handshake de pairing sobre TLS con pinning y confirmación SAS; después implementar transferencia de archivos por streaming.
