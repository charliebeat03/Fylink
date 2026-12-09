# Registro de iteraciones

## Iteración 0 - inicialización
- Se comprobó que el repositorio estaba vacío.
- Se creó README.md en main y rama foundation/initial-spec.
- Se añadieron requisitos, visión, arquitectura, protocolo preliminar, seguridad, Android, Windows, UI/UX, pruebas, releases, TODO, decisiones y estado.
- Se añadieron diez perfiles de agentes especializados.
- Se creó una primera propuesta vectorial de marca y seis iconos SVG de interfaz.
- Se creó el script de exportación PNG/ICO y workflow.
- Workflow 48214275142: éxito. ZIP verificado con 16 archivos, PNGs y un ICO Windows multirresolución.
- No se ejecutó código de aplicación ni pruebas de conectividad.

## Iteración 1 - protocolo y seguridad v1
- Se definió framing TCP con longitud uint32 big-endian, tipo y payload.
- Se definieron frames JSON y binarios, UUID en orden de red, límites y lectura exacta.
- Se especificaron mensajes de sesión, pairing, chat y transferencias.
- Se definió flujo de transferencia con temporal, streaming, SHA-256 y publicación tras verificación.
- Se especificó discovery UDP mínimo, fallback manual/QR y mDNS opcional.
- Se documentó TLS 1.2 mínimo, autenticación mutua, SAS comparado en ambos dispositivos y pinning.
- Se añadieron ejemplos y códigos de error estables.
- Validación: revisión documental. No se ejecutaron sockets, criptografía ni interoperabilidad.
