# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene la base documental, visual y de red de Android y Windows. La PR #1 sigue abierta hacia main. Todavía no existe una versión funcional de transferencia entre dispositivos.

## Implementado
- Android Flutter: interfaz inicial, codec JSON/binario, identidad RSA persistente, SAS y transporte TCP/TLS.
- Android: discovery UDP broadcast y lector/escritor de frames sobre streams TCP, con lectura exacta ante fragmentación y conservación de frames concatenados.
- Android: almacén local de pins de peers mediante flutter_secure_storage, con validación de huellas SHA-256, listado, sustitución por identidad y revocación.
- Android: construcción de hello v1 con nonce CSPRNG de 32 bytes, certificado DER, huella de identidad, capacidades y metadatos; parser que valida versión, campos, nonce, huella y binding exacto con el certificado TLS observado.
- Windows WPF .NET Framework 4.8: codec de frames, identidad RSA protegida con DPAPI, SAS, transporte TCP/TLS 1.2 y discovery UDP broadcast.
- Windows: almacén de pins DPAPI y primitivas de pairing incluidas explícitamente en el proyecto WPF.
- Windows: construcción de hello v1 con nonce generado por RandomNumberGenerator, certificado DER, huella y metadatos.
- Primitivas de handshake: firma RSA-SHA256 del cliente, verificación de firma en Windows, comparación certificado TLS/hello y cálculo SAS.
- Workflow 48237609488 confirmado exitoso en ambos jobs (Android y Windows). Esta validación cubre el estado de código anterior a la nueva iteración de hello.

## Límites y pendientes
- El hello ya tiene constructores/parsers, pero todavía no se intercambia automáticamente sobre sockets TLS.
- La verificación de firma del cliente en Android servidor sigue pendiente.
- El pinning aún no está conectado al callback de validación TLS ni al estado final del pairing.
- Falta máquina de estados con confirmación SAS bilateral y persistencia de pins solo tras confirmación mutua.
- Falta integrar discovery/listeners y lista de dispositivos en ambas interfaces, además del fallback manual IP/QR.
- Falta selector de archivos, chat y transferencia real con progreso y SHA-256.
- No se han realizado pruebas cruzadas en dispositivos físicos.
- No está lista para pruebas de usuario.

## Siguiente etapa
Conectar hello y pair_begin al transporte TLS, implementar verificación de prueba de posesión en Android y crear la máquina de estados que impida cualquier contenido antes del pairing completo.
