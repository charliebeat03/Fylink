# Seguridad y privacidad

La red local no se considera automáticamente confiable.

## Reglas
- Emparejamiento visible y explícito.
- Mostrar identidad/plataforma del peer antes de aceptar.
- Vincular peers confiables a una identidad criptográfica.
- Canal cifrado y autenticado tras emparejar.
- No aceptar archivos automáticamente por defecto.
- No ejecutar/abrir archivos recibidos automáticamente.
- Validar nombres, rutas, tamaños y metadatos.
- Escribir a temporal y verificar hash antes de publicar.
- No guardar claves ni contenidos en logs.

## Amenazas
Suplantación de dispositivo, peer malicioso, repetición, path traversal, archivos enormes, desconexiones y redes públicas no confiables.

## Pendiente
Definir formato de identidad, trust-on-first-use, revocación de peers, intercambio de claves y biblioteca TLS compatible con Android 8 y Windows elegido. No declarar seguridad completa sin revisión y pruebas.
