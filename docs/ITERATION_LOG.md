# Registro de iteraciones

## Iteración 0 - inicialización
- Repositorio inicializado y rama foundation/initial-spec creada.
- Documentación de producto, requisitos, arquitectura, plataforma, UI/UX, pruebas y releases.
- Diez perfiles de agentes especializados.
- Primera propuesta vectorial de marca y seis iconos SVG.
- Script y workflow de exportación PNG/ICO.
- Workflow 48214275142: éxito; artifact verificado con 16 recursos.
- No se ejecutó código de aplicación ni pruebas de conectividad.

## Iteración 1 - protocolo y seguridad v1
- Framing TCP con longitud uint32 big-endian, tipo y payload.
- Frames JSON y binarios, UUID en orden de red, límites y lectura exacta.
- Mensajes de sesión, pairing, chat y transferencias.
- Transferencia temporal, streaming, SHA-256 y publicación tras verificación.
- Discovery UDP mínimo, fallback manual/QR y mDNS opcional.
- TLS 1.2 mínimo, autenticación mutua, SAS y pinning documentados.
- Ejemplos y códigos de error estables.
- Validación documental; no se ejecutaron sockets ni criptografía.

## Iteración 2 - esqueletos de aplicaciones
- Creada app Android Flutter con primera pantalla de dispositivos y codificador JSON/binario v1.
- Creada app Windows WPF .NET Framework 4.8 con primera pantalla y codec inicial de framing.
- Añadido workflow para análisis/tests Flutter, APK debug y compilación WPF.
- Añadidos tests unitarios iniciales del codec Dart.
- Pendiente ejecutar CI. Las pantallas son esqueletos y no hay conexión/transferencia funcional.
