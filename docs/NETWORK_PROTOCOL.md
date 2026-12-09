# Protocolo Fylink v1

Estado: especificación de implementación para el MVP. No declarar interoperabilidad hasta ejecutar vectores y pruebas Dart↔C#.

## Principios
- TCP protegido por TLS 1.2 o superior.
- JSON UTF-8 para control con framing binario explícito.
- Frames binarios en el mismo flujo TLS, escritos por streaming.
- SHA-256 del archivo completo.
- Compatible con Android API 26+ y Windows 10/11.
- Sin servidor remoto, cuentas ni Internet para el uso normal.
- Discovery nunca autentica ni autoriza una conexión.

## Límites normativos

| Elemento | Límite v1 |
|---|---:|
| JSON de control | 1 MiB |
| Nombre de archivo UTF-8 | 255 bytes |
| Chunk de datos | 256 KiB |
| Transferencias simultáneas por sesión | 2 inicialmente |
| Anuncios por lote de discovery | 16 |
| Timeout de handshake | 10 s |
| Ping | cada 15 s |
| Timeout por inactividad | 45 s |

Comprobar límites antes de reservar memoria o crear archivos. Rechazar longitudes inválidas, desbordamientos, JSON inválido y campos críticos duplicados.

## Framing TCP
Cada frame contiene:
1. length: entero sin signo de 32 bits, big-endian, que cuenta todos los bytes siguientes.
2. kind: un byte.
3. payload: bytes definidos por kind.

Tipos:
- 0x01: JSON UTF-8.
- 0x02: datos binarios de transferencia.

La longitud no incluye los cuatro bytes del prefijo. Longitud mínima 1. Para JSON, máximo 1 MiB + 1 byte de tipo. El receptor lee exactamente los bytes anunciados. Nunca asumir que una lectura TCP equivale a un frame. Tipo desconocido o longitud fuera de rango cierra la sesión.

Cada objeto JSON contiene v, type, id y body. v es el entero 1. id es UUID canónico minúsculo. body es objeto. Los campos desconocidos se ignoran salvo los marcados como requeridos en esta especificación.

## Mensajes de control
### Sesión
- hello: versión, capacidades, identidad pública y nombre visible.
- hello_ack: versión y capacidades negociadas.
- ping / pong: mantener viva la sesión.
- goodbye: cierre limpio.
- error: código estable, mensaje seguro y referencia opcional.

### Emparejamiento
- pair_begin: certificado público DER del cliente, nonce y firma de prueba de posesión.
- pair_confirm: confirmación local del código de seguridad.
- pair_result: resultado y huella fijada.
- peer_revoke: revocación local de confianza.

### Chat
- chat_send: texto UTF-8, máximo 16 KiB.
- chat_ack: confirmación y messageId.
- El texto nunca se interpreta como ruta, URL ejecutable o instrucción.

### Transferencias
- transfer_offer: transferId, nombre, tamaño, SHA-256, MIME informativo y tipo file.
- transfer_decision: accept o reject, con razón opcional.
- transfer_ready: tamaño de chunk y offset inicial.
- transfer_finish: SHA-256 final calculado por el emisor.
- transfer_result: accepted, integrity_failed o rejected.
- transfer_cancel: cancelación explícita.
- transfer_pause / transfer_resume: reservados para una versión posterior.

## Handshake y emparejamiento
1. El servidor presenta su certificado autofirmado en TLS 1.2+. El cliente valida la huella fijada o retiene la huella candidata para mostrar SAS. No se envía contenido antes del emparejamiento.
2. hello del servidor incluye versión, capacidades, certificado DER y nonce aleatorio de 32 bytes.
3. El cliente verifica que el certificado de hello coincide byte por byte con el observado durante el handshake TLS.
4. El cliente envía pair_begin con su certificado DER y firma RSA-SHA256 PKCS#1 v1.5 de los bytes UTF-8 FYLINK-PAIR-V1 || nonce || huella DER SHA-256 del servidor.
5. El servidor valida formato, vigencia, clave pública y firma del certificado cliente.
6. Ambos calculan SHA-256 de los certificados DER, ordenan las huellas lexicográficamente y calculan el SAS según SECURITY.md.
7. Ambos muestran el código de seis dígitos. Cada usuario debe compararlo y confirmar localmente. Un solo rechazo cancela.
8. Tras confirmar en ambos lados, guardar la huella del peer como pin local y responder pair_result.
9. En contactos futuros, cualquier huella distinta bloquea la conexión y exige volver a emparejar.

Este diseño autentica el servidor durante TLS y prueba la posesión del certificado cliente dentro del canal TLS. No requiere certificado cliente durante el handshake TLS, evitando depender del almacén de certificados de usuario en Windows.

## Flujo de transferencia
1. Tras pairing correcto, el emisor envía transfer_offer.
2. El receptor valida nombre, tamaño, espacio, permisos y duplicados.
3. El receptor responde transfer_decision.
4. Si acepta, responde transfer_ready.
5. El emisor envía frames binarios consecutivos.
6. El emisor envía transfer_finish; el receptor calcula SHA-256 local.
7. Solo si coincide, el receptor publica el archivo mediante rename atómico cuando sea posible y responde transfer_result.

## Frame binario
Payload tipo 0x02:
- transferId: 16 bytes UUID en orden de red RFC 4122.
- sequence: uint32 big-endian, empieza en 0 y aumenta de uno en uno.
- offset: uint64 big-endian, posición absoluta del primer byte. En Dart v1 el máximo representable es 2^63−1 bytes.
- data: 1..262144 bytes.

El payload mide entre 29 y 262172 bytes. Offset + tamaño no puede exceder el tamaño ofertado. Rechazar transferId distinto, secuencia inesperada u offset no contiguo. Escribir en streaming, nunca acumular el archivo completo en RAM.

## Discovery UDP
Magic ASCII FYLINK1 seguido de salto de línea y JSON UTF-8 con deviceId, displayName, platform, tcpPort, protocolMin, protocolMax y nonce aleatorio. Datagrama máximo 1200 bytes. No incluir claves privadas, huellas completas, mensajes, nombres de archivos ni datos personales. El anuncio solo descubre candidatos.

mDNS puede añadirse como adaptador, pero no es requisito. QR/código e IP:puerto son fallbacks obligatorios. Permitir copiar dirección y mostrar diagnóstico si multicast o aislamiento de clientes bloquea discovery.

## Versionado
- v=1 en cada mensaje JSON.
- hello incluye protocolMin y protocolMax.
- Negociar solo la intersección de versiones.
- Sin intersección: responder VERSION_UNSUPPORTED cuando sea seguro y cerrar.
- Capacidades opcionales se anuncian por nombre.
- Cambios incompatibles requieren nueva versión.

## Reanudación
No habilitada en MVP. Se reserva transferId, tamaño, SHA-256, offset confirmado y archivo temporal persistente. Nunca confiar en offsets sin verificar el parcial.

## Aceptación
- Dart y C# producen los mismos bytes para vectores JSON y binarios.
- Parser correcto ante lecturas fragmentadas y frames concatenados.
- Rechazo de longitudes inválidas, mensajes excesivos, JSON malformado y chunks fuera de orden.
- Foto transferida en ambas direcciones con hash idéntico.
- Desconexión nunca deja un archivo final truncado ni estado completado.
