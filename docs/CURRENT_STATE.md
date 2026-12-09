# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene la base documental, visual y de red de Android y Windows. La PR #1 sigue abierta hacia main. Todavía no existe una versión funcional de transferencia entre dispositivos.

## Implementado
- Android Flutter: interfaz inicial, codec JSON/binario, identidad RSA persistente, SAS y transporte TCP/TLS.
- Android: discovery UDP broadcast y lector/escritor de frames sobre streams TCP, con lectura exacta ante fragmentación y conservación de frames concatenados.
- Android: almacén local de pins de peers mediante flutter_secure_storage, con validación de huellas SHA-256, listado, sustitución por identidad y revocación.
- Windows WPF .NET Framework 4.8: codec de frames, identidad RSA protegida con DPAPI, SAS, transporte TCP/TLS 1.2 y discovery UDP broadcast.
- Windows: almacén de pins cifrado con DPAPI CurrentUser, con validación de registros, listado, sustitución por identidad y revocación.
- Primitivas de handshake v1 en ambas plataformas: binding del certificado hello al certificado TLS, desafío firmado del cliente, verificación RSA-SHA256 en Windows, comprobación de pins y cálculo SAS sobre certificados DER en Android.
- Vectores compartidos para framing y SAS; tests Dart de framing, SAS, discovery, streams fragmentados/concatenados y validación de registros de pins.
- Workflow 48222307137: Android analyze, pruebas, APK debug y subida de artifact exitosos; build WPF y subida de artifact exitosos.

## Límites y pendientes
- El almacén de pins está implementado, pero aún no está conectado al flujo de handshake ni a la decisión de confianza de TLS.
- Discovery UDP es best-effort; firewall, aislamiento Wi-Fi y políticas del hotspot pueden bloquearlo.
- Falta handshake de aplicación, verificación de firmas de desafío y coincidencia entre certificado TLS y certificado anunciado, SAS en ambos extremos y persistencia de pins solo tras confirmación mutua.
- Falta integrar listeners, discovery y lista de dispositivos en ambas interfaces, además del fallback manual IP/QR.
- Falta selector de archivos, chat y transferencia real con progreso y SHA-256.
- No se han realizado pruebas cruzadas en dispositivos físicos.
- No está lista para pruebas de usuario.

## Siguiente etapa
Implementar el handshake autenticado y conectar el almacén de pins a la política TLS. Después integrar los servicios de red en ambas interfaces y construir el flujo de transferencia de fotos.
