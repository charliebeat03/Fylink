# Estado actual

Fecha: 2026-12-10

## Estado
La rama foundation/initial-spec contiene la base documental, visual y de red de Android y Windows. La PR #1 sigue abierta hacia main. Todavía no existe una versión funcional de transferencia entre dispositivos.

## Implementado
- Android Flutter: interfaz inicial, codec JSON/binario, identidad RSA persistente, SAS y transporte TCP/TLS.
- Android: discovery UDP broadcast, stream TCP y almacenamiento local seguro de peers.
- Android: construcción y validación de hello v1, con nonce CSPRNG, certificado DER, fingerprint y binding TLS.
- Android: validación de pair_begin con X.509, vigencia, RSA >=2048 bits, fingerprint y firma RSA-SHA256 PKCS#1. El parser usa las estructuras X.509 vigentes de basic_utils.
- Android: PairingApproval exige confirmación local y remota antes de guardar el pin; PairingSessionGate bloquea mensajes de aplicación y frames binarios antes de paired.
- Windows WPF .NET Framework 4.8: codecs, identidad RSA protegida por DPAPI, SAS, TLS 1.2, discovery UDP y almacenamiento de peers.
- Windows: validación de hello y pair_begin, binding TLS/hello, fingerprint y firma RSA-SHA256.
- Windows: PairingApproval y PairingSessionGate equivalentes; el pin solo se persiste tras confirmación local y remota.
- Workflow 48238856181: analyze, pruebas, APK debug y compilación WPF correctos para la iteración 9.
- Workflow 48570740187: Windows compiló correctamente; Android falló en analyze por tres avisos de API X.509 obsoleta, ahora corregidos. La ejecución se disparó antes de incorporar la iteración 11.

## Límites y pendientes
- La máquina de aprobación y el gate están implementados como componentes puros, pero aún no están conectados al ciclo de vida de sockets TLS.
- Falta el intercambio automático hello/pair_begin/pair_confirm/pair_result y la comprobación de pins en el callback TLS.
- Falta integrar discovery/listeners y lista de dispositivos en ambas interfaces, además de IP/QR manual.
- Falta selector de archivos, chat y transferencia real con progreso y SHA-256.
- No se han realizado pruebas cruzadas en dispositivos físicos.
- No está lista para pruebas de usuario.

## Siguiente etapa
Validar las iteraciones 10 a 12 y conectar la máquina de aprobación al transporte TLS y a las interfaces.
