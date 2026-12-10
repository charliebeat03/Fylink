# Estado actual

Fecha: 2026-12-10

## Estado
La rama `foundation/initial-spec` contiene la base documental, visual y de red de Android y Windows. La PR #1 sigue abierta hacia `main`. Todavía no existe una versión funcional de transferencia entre dispositivos y no debe entregarse como lista para pruebas de usuario.

## Implementado
- Android Flutter: interfaz inicial, codec JSON/binario, identidad RSA persistente, SAS y transporte TCP/TLS.
- Android: discovery UDP broadcast, stream TCP y almacenamiento local seguro de peers.
- Android: construcción y validación de hello v1, nonce CSPRNG, certificado DER, fingerprint y binding TLS.
- Android: validación de pair_begin con X.509, vigencia, RSA >=2048, fingerprint y firma RSA-SHA256 PKCS#1.
- Android: PairingApproval exige confirmación local y remota antes de guardar el pin; PairingSessionGate bloquea datos de aplicación y frames binarios antes de paired.
- Windows WPF .NET Framework 4.8: codecs, identidad RSA protegida por DPAPI, SAS, TLS 1.2, discovery UDP y almacenamiento de peers.
- Windows: validación de hello y pair_begin, binding TLS/hello, fingerprint y firma RSA-SHA256.
- Windows: PairingApproval y PairingSessionGate equivalentes; el pin solo se persiste tras confirmación local y remota.
- Iteración 13 en curso: corregir la verificación RSA en Android usando el SubjectPublicKeyInfo DER extraído del certificado. El CI anterior detectó que 20 pruebas pasaban y 2 pruebas de verificación de firma fallaban.
- Método de trabajo y cadencia documentados en `WORKING_METHOD.md`.

## Límites y pendientes
- La máquina de aprobación y el gate aún no están conectados al ciclo de vida de sockets TLS.
- Falta el intercambio automático hello/pair_begin/pair_confirm/pair_result y la comprobación de pins en conexiones reales.
- Falta integrar discovery/listeners y lista de dispositivos en ambas interfaces, además de IP/QR manual.
- Falta selector de archivos y transferencia real con progreso y SHA-256.
- No se han realizado pruebas cruzadas en dispositivos físicos.
- No entregar builds ni declarar la app lista para probar hasta completar el flujo Android↔Windows.

## Siguiente etapa
1. Completar y validar la corrección de verificación RSA detectada por CI.
2. Implementar el coordinador de pairing conectado a TLS, con pinning y gate de sesión.
3. Integrar discovery/listener y controles de conexión en Android y Windows.
4. Implementar transferencia de archivos en streaming, verificación SHA-256 y pruebas de protocolo.
