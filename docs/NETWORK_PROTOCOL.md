# Protocolo de red (borrador)

## Objetivos
Un protocolo versionado, pequeño e interoperable entre Dart y C#.

## Transporte
- UDP/mDNS: anuncios de descubrimiento.
- TCP: canal de control y datos.
- JSON: metadatos y mensajes de control con longitud/framing definido.
- Streaming binario: bloques enviados directamente a disco.
- SHA-256: integridad de contenido.

## Mensajes conceptuales
hello, pair_request, pair_accept, pair_reject, ping, chat_message, transfer_offer, transfer_accept, transfer_chunk, transfer_pause, transfer_resume, transfer_cancel, transfer_complete y error.

## Transferencia
1. Oferta con ID, nombre, tamaño y hash esperado.
2. Validación del receptor: espacio, permisos y colisiones.
3. Aceptación/rechazo explícito.
4. Envío por bloques.
5. Escritura temporal y progreso.
6. Verificación SHA-256.
7. Renombrado/publicación final y confirmación.

## Reanudación
No prometerla en el MVP. Diseñar IDs y offsets confirmados para habilitarla más adelante.

## Seguridad
Autenticación de peers, canal cifrado, límites de mensajes, validación de rutas/nombres, control de concurrencia y rechazo de versiones incompatibles.
