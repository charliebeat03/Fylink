# Protocolo de chat local Fylink v1

## Objetivo
Permitir conversaciones de texto entre dos dispositivos ya emparejados. El chat funciona únicamente mientras existe una sesión local activa. No utiliza Internet, cuentas, nube ni un servidor central.

## Principios
- El canal es el mismo socket TCP/TLS autenticado por el pairing y protegido por el PairingSessionGate.
- Un único componente propietario lee frames de cada sesión. Chat y transferencia nunca pueden competir por el mismo reader o Stream.
- Los mensajes son texto plano UTF-8. No se ejecuta HTML, Markdown activo ni contenido recibido.
- Los adjuntos reutilizan el protocolo de transferencia binaria actual y aparecen como burbujas vinculadas a su transferId.
- La pérdida de la conexión no debe borrar el historial local.

## Mensajes de control
Todos los mensajes usan el envelope v1 existente: v, type, id UUID canónico y body.

### chat_message
Body:
- messageId: UUID v4 único del mensaje.
- sentAt: fecha UTC ISO-8601.
- text: texto UTF-8 de 1 a 4.000 caracteres; máximo 16 KiB codificados.
- sequence: entero positivo y creciente por emisor y sesión.
- attachmentTransferId: opcional; referencia una transferencia de archivo completada o en curso.

### chat_ack
Body:
- messageId: UUID del mensaje reconocido.
- status: received o rejected.
- reason: opcional, código corto cuando se rechaza.

El acuse received confirma que el otro extremo validó y aceptó el mensaje en su cola local. No equivale a leído. El estado leído queda fuera de la primera versión.

## Reglas de validación
- Rechazar envelopes con versión, UUID, campos o tipos incorrectos.
- Rechazar texto vacío, texto mayor de 4.000 caracteres o payload superior a 16 KiB.
- Eliminar caracteres de control no permitidos, preservando saltos de línea.
- Deduplicar por messageId; un duplicado no crea una segunda burbuja y debe recibir el mismo acuse.
- Detectar saltos de sequence; registrar la anomalía sin reordenar mensajes silenciosamente.
- Un mensaje solo se acepta si el gate de pairing está abierto.
- No confiar en la hora remota para ordenar; usar sequence y conservar sentAt solo como metadato de presentación.

## Router único de sesión
FylinkSessionChannel será el único consumidor del reader TLS:
1. Lee y decodifica cada frame una sola vez.
2. Envía chat_message y chat_ack al flujo de chat.
3. Envía mensajes transfer_* y frames binarios al motor de transferencia activo.
4. Rechaza tipos desconocidos o mensajes fuera de estado.
5. Serializa escrituras para que mensajes de chat no intercalen bytes dentro de un frame binario.

El router debe soportar chat durante una transferencia sin consumir ni alterar chunks. El motor de transferencia recibe únicamente frames que pertenecen a su transferId.

## Estados de interfaz
- sending: mensaje enviado localmente, esperando acuse.
- delivered: el otro dispositivo confirmó recepción.
- failed: no se recibió acuse o el canal se cerró.
- received: mensaje entrante aceptado.

No mostrar read/seen hasta que exista un mensaje explícito de lectura.

## Historial y privacidad
- Primera implementación: historial local por dispositivo, sin sincronización remota.
- No guardar mensajes en la nube ni en logs de diagnóstico.
- Eliminar historial local no revoca el emparejamiento.
- La persistencia SQLite se integrará después de estabilizar el router y el modelo de mensajes.

## Adjuntos
- Un archivo adjunto se transfiere con transfer_offer/transfer_* y su hash SHA-256 existente.
- La burbuja guarda transferId, nombre, tamaño, MIME, dirección y estado final.
- No duplicar el contenido binario dentro de chat_message.

## Pruebas obligatorias
- Texto simple, acentos, emojis y saltos de línea.
- Mensaje vacío, límite exacto, límite excedido y payload inválido.
- Duplicado, sequence fuera de orden y ACK duplicado.
- Chat durante envío y recepción de archivo.
- Desconexión antes y después del ACK.
- Interoperabilidad Dart↔C# con vectores JSON byte-exactos.