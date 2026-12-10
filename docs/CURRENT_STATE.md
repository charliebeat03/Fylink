# Estado actual

Fecha: 2026-12-10

## Estado
La rama foundation/initial-spec contiene la base documental, visual y de red de Android y Windows. La PR #1 sigue abierta hacia main. Todavía no existe una versión funcional de transferencia entre dispositivos.

## Implementado
- Android Flutter: interfaz inicial, codec JSON/binario, identidad RSA persistente, SAS y transporte TCP/TLS.
- Android: discovery UDP broadcast y lector/escritor de frames sobre streams TCP, con lectura exacta ante fragmentación y conservación de frames concatenados.
- Android: almacén local de pins de peers mediante flutter_secure_storage, con validación de huellas SHA-256, listado, sustitución por identidad y revocación.
- Android: construcción y validación del hello v1, con nonce CSPRNG de 32 bytes, certificado DER, huella y binding exacto con el certificado TLS.
- Android: verificación de pair_begin con certificado X.509, vigencia, clave RSA de al menos 2048 bits, huella SHA-256 y firma RSA-SHA256 PKCS#1.
- Windows WPF .NET Framework 4.8: codec de frames, identidad RSA protegida con DPAPI, SAS, transporte TCP/TLS 1.2 y discovery UDP broadcast.
- Windows: almacén de pins DPAPI y primitivas de pairing incluidas explícitamente en el proyecto WPF.
- Windows: construcción y validación de hello v1, binding certificado TLS/hello, validación de pair_begin y verificación RSA-SHA256.
- Workflow 48238856181 confirmado exitoso en Android y Windows, incluyendo analyze, tests, APK debug y compilación WPF. Corresponde al código de la iteración 9; validar las iteraciones 10 y 11 con una ejecución nueva.

## Límites y pendientes
- Los parsers y verificadores están implementados, pero aún no se intercambian automáticamente sobre sockets TLS.
- El pinning todavía no está conectado al callback TLS ni al estado final del pairing.
- Falta máquina de estados bilateral que persista pins solo después de ambas confirmaciones.
- Falta integrar discovery/listeners y lista de dispositivos en ambas interfaces, además del fallback manual IP/QR.
- Falta selector de archivos, chat y transferencia real con progreso y SHA-256.
- No se han realizado pruebas cruzadas en dispositivos físicos.
- No está lista para pruebas de usuario.

## Siguiente etapa
Crear una máquina de estados compartida conceptualmente para hello, prueba de identidad, confirmación SAS bilateral y persistencia segura de pins; luego conectarla a los sockets y las interfaces.
