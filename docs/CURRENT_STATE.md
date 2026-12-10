# Estado actual

Fecha: 2026-12-10

## Estado
La rama `foundation/initial-spec` contiene la base documental, visual y de red de Android y Windows. La PR #1 sigue abierta hacia `main`. Todavía no existe una versión funcional de transferencia entre dispositivos y no debe entregarse como lista para pruebas de usuario.

## Implementado
- Android Flutter: interfaz inicial, codec JSON/binario, identidad RSA persistente, SAS y transporte TCP/TLS.
- Android: discovery UDP broadcast, stream TCP y almacenamiento local seguro de peers.
- Android: construcción y validación de hello v1, nonce CSPRNG, certificado DER, fingerprint y binding TLS.
- Android: validación de pair_begin con X.509, vigencia, RSA >=2048, fingerprint y firma RSA-SHA256 PKCS#1.
- Android: UUID persistente de instalación independiente del fingerprint, con migración automática.
- Android: extracción de SubjectPublicKeyInfo DER desde hexadecimal según la API real de basic_utils, con comprobación de modulus y exponente.
- Android: PairingApproval exige confirmación local y remota antes de guardar el pin; PairingSessionGate bloquea datos de aplicación y frames binarios antes de paired.
- Windows WPF .NET Framework 4.8: codecs, identidad RSA protegida por DPAPI, SAS, TLS 1.2, discovery UDP y almacenamiento de peers.
- Windows: validación de hello y pair_begin, binding TLS/hello, fingerprint y firma RSA-SHA256.
- Windows: UUID persistente de instalación protegido con DPAPI.
- Windows: PairingApproval y PairingSessionGate equivalentes; el pin solo se persiste tras confirmación local y remota.
- Método de trabajo, cadencia y control de entregables documentados en `WORKING_METHOD.md`.
- CI 48574673130 sobre commit `c218e6679a14b7c5ab9f96823500a1290288a49f`: Android analyze, tests, APK debug y artifact correctos; build WPF y artifact correctos. Ambos jobs terminaron en success.

## Límites y pendientes
- Las primitivas de pairing y el gate todavía no están conectados al ciclo de vida de sockets TLS.
- El intercambio automático `hello/pair_begin/pair_confirm/pair_result` todavía no está implementado.
- La especificación de integración y sus criterios de aceptación están en `PAIRING_SESSION_PROTOCOL.md`.
- Falta aplicar la política de pins a conexiones reales y cerrar sockets ante errores de handshake.
- Falta integrar discovery/listeners y lista de dispositivos en ambas interfaces, además de IP/QR manual.
- Falta selector de archivos y transferencia real con progreso y SHA-256.
- No se han realizado pruebas cruzadas en dispositivos físicos.
- No entregar builds ni declarar la app lista para probar hasta completar el flujo Android↔Windows.

## Siguiente etapa
1. Implementar el coordinador de pairing de sesión según `PAIRING_SESSION_PROTOCOL.md`, en Dart y C#.
2. Añadir pruebas de integración con sockets/streams loopback para ambos roles y casos de rechazo.
3. Integrar discovery/listener y controles de conexión en Android y Windows.
4. Implementar transferencia de archivos en streaming, verificación SHA-256 y pruebas de protocolo.
