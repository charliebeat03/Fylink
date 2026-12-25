# Pairing de sesión sobre TLS

Estado: coordinadores de sesión implementados en Dart y C#; integración con UI/listeners y pruebas loopback automatizadas pendientes.

## Objetivo

Convertir las primitivas existentes (`hello`, `pair_begin`, SAS, aprobación mutua, pin store y gate) en una sesión TLS verificable. El discovery UDP solo localiza candidatos y nunca concede confianza.

## Roles y orden

La conexión TCP/TLS puede iniciarse desde cualquiera de las dos interfaces. Para el handshake de aplicación, el extremo que acepta el socket actúa como **host** y el que conecta como **joiner**. No se debe inferir el rol a partir de Android/Windows.

1. El host crea un nonce criptográfico nuevo de 32 bytes y envía `hello` con versión, identidad, certificado DER, nombre, plataforma y puerto.
2. El joiner compara byte a byte el certificado de `hello` con el certificado presentado por el socket TLS, comprueba el UUID persistente `deviceId`, versión, metadatos y nonce.
3. El joiner envía `pair_begin`: su certificado DER, fingerprint y firma RSA-SHA256/PKCS#1 del desafío `FYLINK-PAIR-V1 || nonce || SHA256(certificado host)`.
4. El host valida vigencia, clave RSA de al menos 2048 bits, fingerprint y prueba de posesión. Después envía su propio `pair_begin` firmado con el mismo nonce y la huella del certificado del joiner. Así ambos extremos prueban posesión de su clave privada.
5. Ambos calculan el SAS con el mismo nonce y las dos huellas ordenadas. La UI debe mostrar el mismo código en ambos equipos y pedir confirmación explícita. No se acepta una aprobación por timeout, por discovery ni por una confirmación de la otra parte.
6. Cada extremo envía `pair_confirm` con `approved: true|false` y el SAS asociado. El receptor comprueba que la confirmación corresponde al SAS de esta sesión. Un rechazo, SAS incorrecto, mensaje fuera de orden, timeout o desconexión aborta y cierra el socket.
7. Solo cuando hay aprobación local y remota se guarda el pin del otro extremo. El guardado debe completarse antes de declarar la sesión emparejada.
8. Cada extremo envía `pair_result` con `status: paired|rejected|storage_error`. Solo el resultado remoto `paired`, junto con el guardado local exitoso, permite abrir el gate de datos. Si el peer informa error o la conexión cae antes de confirmar el resultado, la sesión actual no se considera emparejada y se cierra; la próxima conexión debe volver a validar el pin guardado.
9. Una vez paired, los controles de transferencia/chat y los frames binarios pueden pasar por el gate. Antes de ese momento, únicamente se permiten los mensajes de handshake y cierre/error.

## Contrato de mensajes

Todos los mensajes usan el envelope v1 existente: `v`, `type`, `id` UUID y `body`.

- `hello`: `protocolMin`, `protocolMax`, `deviceId`, `displayName`, `platform`, `tcpPort`, `certificateDer`, `nonce`, `capabilities`.
- `pair_begin`: `certificateDer`, `fingerprint`, `deviceId`, `displayName`, `platform`, `signature`. All identity fields are mandatory. `fingerprint` is the SHA-256 certificate fingerprint; `deviceId` is a persistent random UUID generated once per installation and remains stable if the certificate is rotated.
- `pair_confirm`: `approved` boolean y `sas` de seis dígitos. Un rechazo no incluye información sensible adicional.
- `pair_result`: `status` enum (`paired`, `rejected`, `storage_error`).

Los mensajes duplicados, UUID repetidos, campos obligatorios ausentes, tipos incorrectos y transiciones inesperadas se consideran errores de protocolo. Limitar tamaños y aplicar timeout de handshake. No registrar certificados completos, firmas, nonces ni claves.

## Política de certificados y pins

- TLS debe cifrar el canal, pero el certificado autofirmado no se considera confiable solo por completar TLS.
- El callback TLS puede permitir provisionalmente el certificado autofirmado para establecer el canal; inmediatamente después, el handshake de aplicación debe exigir coincidencia exacta entre certificado TLS y certificado DER de `hello`.
- El `deviceId` persistente identifica la instalación y no se deriva del certificado. Si ya existe un pin para ese dispositivo, cualquier cambio de fingerprint debe abortar sin mostrar un flujo normal de primer emparejamiento. El cambio requiere revocación explícita del pin anterior y un nuevo emparejamiento iniciado por el usuario.
- Nunca aceptar certificados remotos de forma silenciosa ni permitir mensajes de aplicación/binarios antes de `paired`.

## Criterios de aceptación para la integración

- Pruebas de host y joiner con streams/socket loopback, no solo tests de funciones aisladas.
- Mismo SAS en ambos roles.
- Aprobación bilateral y persistencia exitosa requeridas para abrir el gate.
- Rechazo local/remoto, firma inválida, certificado TLS distinto de hello, fingerprint cambiado, SAS distinto, mensaje fuera de orden, timeout y fallo de almacenamiento cierran la sesión.
- Confirmar que un frame binario y un `transfer_offer` no cruzan el gate antes de paired.
- Ejecutar analyze, tests, APK debug y build WPF en CI. No equivale a prueba física Android↔Windows.
