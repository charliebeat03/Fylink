# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene la base documental, visual y de red de Android y Windows. La PR #1 sigue abierta hacia main. Todavía no existe una versión funcional de transferencia entre dispositivos.

## Implementado
- Android Flutter: interfaz inicial, codec JSON/binario, identidad RSA persistente, SAS y transporte TCP/TLS.
- Android: discovery UDP broadcast y lector/escritor de frames sobre streams TCP, con lectura exacta ante fragmentación y conservación de frames concatenados.
- Windows WPF .NET Framework 4.8: codec de frames, identidad RSA protegida con DPAPI, SAS, transporte TCP/TLS 1.2 y discovery UDP broadcast.
- Vectores compartidos para framing y SAS.
- Tests Dart de framing, SAS, discovery y streams fragmentados/concatenados.
- Workflow CI 48222307137: Android analyze, pruebas, APK debug y subida de artifact exitosos; build WPF y subida de artifact exitosos.

## Límites y pendientes
- Discovery UDP es best-effort; firewall, aislamiento Wi-Fi y políticas del hotspot pueden bloquearlo.
- Falta integrar listeners, discovery y lista de dispositivos en ambas interfaces, además del fallback manual IP/QR.
- Falta handshake de aplicación, comprobación criptográfica de certificados observados por TLS, SAS en ambos extremos y almacenamiento/revocación de pins.
- Falta selector de archivos, chat y transferencia real con progreso y SHA-256.
- No se han realizado pruebas cruzadas en dispositivos físicos.
- No está lista para pruebas de usuario.

## Siguiente etapa
Implementar el handshake autenticado y el almacenamiento de peers; integrar después los servicios en ambas interfaces y construir el flujo de transferencia de fotos.
