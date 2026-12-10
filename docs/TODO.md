# TODO priorizado

## P0: fundación y seguridad
- [x] Repositorio, documentación, marca inicial y scaffolds.
- [x] Protocolo v1, vectores JSON/binario/SAS y codecs Dart/C#.
- [x] Identidad RSA persistente, fingerprint y firma de desafío en ambas plataformas.
- [x] SAS de seis dígitos equivalente y almacenamiento local de pins.
- [x] Constructores y validadores hello v1 con nonce CSPRNG y binding TLS.
- [x] Validación pair_begin, certificado X.509, vigencia, RSA >=2048, fingerprint y firma en ambas plataformas.
- [x] Máquina de aprobación mutua y gate de sesión como componentes aislados.
- [ ] Corregir y dejar verde la prueba de verificación RSA Android detectada por CI, incluida la extracción hexadecimal y el análisis estático.
- [ ] Integrar handshake y pinning con sockets TLS reales.
- [ ] Aprobar icono y completar pantallas Figma.

## P1: conectividad
- [x] Primitivas TCP/TLS y discovery LAN UDP broadcast.
- [x] Reader/writer Dart tolerante a fragmentación y concatenación TCP.
- [ ] Integrar hello/pair_begin/pair_confirm/pair_result sobre sockets TLS.
- [ ] Conectar pinning al callback TLS y bloquear certificados cambiados.
- [ ] Integrar discovery y listeners en ambas interfaces.
- [ ] Añadir conexión manual IP:puerto y QR.
- [ ] Añadir permisos de red Android y validar compatibilidad Android 8+.

## P2: MVP
- [ ] Selector de archivos y recepción con diálogo/SAF.
- [ ] Emparejar Android y Windows en LAN/hotspot.
- [ ] Enviar y recibir foto en ambas direcciones.
- [ ] Progreso, cancelación básica y verificación SHA-256.
- [ ] Pruebas físicas en Wi-Fi y hotspots.

## P3: producto
- [ ] Historial local persistente.
- [ ] Chat local.
- [ ] Colas, carpetas, conflictos y recuperación.
- [ ] Pausa/reanudación segura.
- [ ] Diagnóstico, instaladores y releases.

## Proceso
- [x] Cadencia de 2-3 iteraciones por actualización, documentación en cada lote y CI revisado antes de informar, registrada en `WORKING_METHOD.md`.
