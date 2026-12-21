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
Cada frame contiene length uint32 big-endian, kind byte y payload. El prefijo no cuenta sus propios cuatro bytes. kind 0x01 es JSON UTF-8 y kind 0x02 datos binarios. El receptor lee exactamente el tamaño anunciado, sin asumir que un evento TCP equivale a un frame.

Cada objeto JSON contiene v=1, type, id UUID canónico minúsculo y body objeto.

## Mensajes
- Sesión: hello, hello_ack, ping, pong, goodbye, error.
- Pairing: pair_begin, pair_confirm, pair_result, peer_revoke.
- Chat: chat_send, chat_ack.
- Transferencia: transfer_offer, transfer_decision, transfer_ready, transfer_finish, transfer_result, transfer_cancel.

## Handshake
1. Servidor presenta certificado autofirmado TLS 1.2+.
2. Servidor envía hello con versión, capacidades, certificado DER y nonce aleatorio de 32 bytes.
3. Cliente compara el certificado del hello byte a byte con el observado durante TLS y verifica fingerprint.
4. Cliente envía pair_begin con certificado DER y firma RSA-SHA256 PKCS#1 de UTF-8 FYLINK-PAIR-V1 || nonce || SHA256(certificado DER servidor).
5. Servidor valida DER, vigencia, clave RSA >=2048, fingerprint y firma de posesión.
6. Ambos calculan SAS de seis dígitos con las huellas DER ordenadas y el nonce.
7. Ambos usuarios comparan y confirman localmente. Un rechazo cancela.
8. Cada lado envía pair_confirm. Solo cuando la confirmación local y remota sean positivas se persiste el pin y se emite pair_result.
9. Antes de ese estado, solo se permiten mensajes del handshake, error y cierre. Se rechazan chat, transferencias y frames binarios.
10. En futuras conexiones, la huella fijada debe coincidir exactamente; una huella distinta bloquea la sesión y requiere emparejamiento explícito.

La aprobación mutua y el gate ya están conectados a coordinadores TLS en Dart/C# y a las interfaces de conexión. El servidor no solicita certificado cliente a nivel TLS; la identidad del cliente se autentica mediante pair_begin y su firma de posesión dentro del canal TLS. Las sesiones conservan el reader/writer Android y el stream TLS Windows para iniciar el protocolo de transferencia tras el handshake.

## Transferencia
Los validadores y motores streaming están implementados en Dart y C#. Android y Windows ya exponen selección de archivo, recepción bajo consentimiento, carpeta de destino y progreso. Android cuenta con una prueba TLS loopback de envío/recepción, incluyendo archivo vacío. La prueba cruzada Android↔Windows y la cancelación segura siguen pendientes. Se añade un test loopback C# ejecutable en el runner Windows para comprobar el framing binario, la integridad SHA-256 y los archivos vacíos.

1. Emisor envía transfer_offer con ID, nombre, tamaño, SHA-256, MIME informativo y tipo file.
2. Receptor valida nombre, tamaño y duplicados, solicita consentimiento y selecciona el directorio de destino. El MVP no sobrescribe nombres existentes.
3. Receptor responde transfer_decision.
4. Si acepta, responde transfer_ready.
5. Emisor transmite frames binarios consecutivos de hasta 256 KiB; sequence y offset deben ser contiguos.
6. Emisor envía transfer_finish; receptor calcula SHA-256 local sobre el archivo temporal.
7. Solo si coinciden tamaño, hash ofertado, hash final y bytes reportados, receptor publica el archivo mediante rename/move dentro del mismo directorio y responde transfer_result.

## Frame binario
Payload tipo 0x02: transferId 16 bytes UUID orden de red, sequence uint32 big-endian, offset uint64 big-endian y data de 1..262144 bytes. Offset + tamaño no puede exceder el tamaño ofertado. Rechazar transferId, secuencia u offset no contiguos. Escribir en streaming, nunca acumular el archivo completo en RAM.

## Discovery UDP
Magic ASCII FYLINK1\n seguido de JSON UTF-8 con deviceId, displayName, platform, tcpPort, protocolMin, protocolMax y nonce aleatorio. Máximo 1200 bytes. No incluir claves privadas, mensajes ni nombres de archivos. El anuncio solo descubre candidatos.

IP:puerto manual está integrado en ambas interfaces como fallback si broadcast no funciona. QR/código sigue pendiente.

## Versionado
- v=1 en cada mensaje.
- hello anuncia protocolMin y protocolMax; negociar intersección.
- Sin intersección, responder VERSION_UNSUPPORTED cuando sea seguro y cerrar.
- Capacidades opcionales se anuncian por nombre.

## Reanudación
No habilitada en MVP. Nunca confiar en offsets de archivos parciales sin verificar.

## Aceptación
- Dart y C# producen los mismos bytes para vectores JSON/binarios.
- Parser correcto ante fragmentación y concatenación TCP.
- Rechazo de longitudes inválidas, JSON malformado y chunks fuera de orden.
- Foto transferida en ambas direcciones con hash idéntico.
- Desconexión nunca deja archivo final truncado ni estado completado.
