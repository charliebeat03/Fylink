# Registro de iteraciones

## Iteración 0 - inicialización
- Repositorio inicializado y rama foundation/initial-spec creada.
- Documentación de producto, requisitos, arquitectura, plataformas, UI/UX, pruebas y releases.
- Diez perfiles de agentes especializados.
- Primera propuesta vectorial de marca y seis iconos SVG.
- Script y workflow de exportación PNG/ICO.
- Workflow 48214275142: éxito; artifact verificado con 16 recursos.

## Iteración 1 - protocolo y seguridad v1
- Framing TCP con longitud uint32 big-endian, tipo y payload.
- Frames JSON/binarios, UUID en orden de red, límites y lectura exacta.
- Mensajes de sesión, pairing, chat y transferencias.
- Transferencia temporal, streaming, SHA-256 y publicación tras verificación.
- Discovery UDP mínimo, fallback manual/QR y mDNS opcional.
- TLS 1.2 mínimo, autenticación mutua, SAS y pinning documentados.
- Ejemplos, códigos de error y vectores byte-exactos compartidos.
- Validación documental, sin pruebas de sockets ni criptografía.

## Iteración 2 - esqueletos y codecs
- App Android Flutter con pantalla inicial y codec JSON/binario.
- App Windows WPF .NET Framework 4.8 con pantalla inicial y codec de framing.
- Tests Dart para vectores JSON/binarios y mensajes inválidos.
- CI configurado para Flutter y WPF.
- Build WPF confirmado exitoso en CI tras corregir el proyecto.
- Android CI tuvo fallos iniciales por un test generado y advertencias; se corrigieron y la validación nueva está en curso.
- No existe todavía discovery, pairing TLS ni transferencia real.
