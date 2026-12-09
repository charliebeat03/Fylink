# Registro de iteraciones

## Iteración 0 - inicialización
- Repositorio y rama foundation/initial-spec.
- Documentación de producto, requisitos, arquitectura, plataformas, UI/UX, pruebas y releases.
- Diez perfiles de agentes especializados.
- Primera propuesta de marca SVG y seis iconos.
- Script y workflow de exportación PNG/ICO.
- Workflow 48214275142: éxito; artifact verificado con 16 recursos.

## Iteración 1 - protocolo y seguridad
- Especificación de framing TCP, mensajes JSON, chunks binarios y discovery.
- Política de TLS 1.2 mínimo, identidad autofirmada, firma de desafío, SAS y pinning.
- Vectores byte-exactos JSON, binario y SAS.
- Se documentó que el diseño no sustituye pruebas criptográficas ni auditoría.

## Iteración 2 - esqueletos y codecs
- App Android Flutter con pantalla inicial y codec de framing.
- App Windows WPF .NET Framework 4.8 con pantalla inicial y codec.
- Tests Dart de JSON, binario y entradas inválidas.
- CI para analyze/tests/APK y build WPF.
- Se detectaron y corrigieron dependencias Android incompatibles y una inclusión de fuente faltante en el proyecto WPF; la validación de la revisión actual está en curso.

## Iteración 3 - identidad y pairing base
- Android genera identidad RSA autofirmada y guarda material mediante flutter_secure_storage.
- Windows genera identidad RSA y protege PFX con DPAPI CurrentUser.
- Ambas implementaciones exponen huella SHA-256 y firma RSA-SHA256 del desafío.
- SAS de seis dígitos implementado en Dart y C# con vector común 945779.
- Parser Dart valida frames JSON y binarios completos; C# ya codifica chunks binarios.
- No hay todavía sockets TLS, discovery ni transferencias reales.
