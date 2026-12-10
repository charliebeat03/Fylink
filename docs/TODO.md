# TODO priorizado

## P0: fundación
- [x] Repositorio, documentación, marca inicial y scaffolds.
- [x] Protocolo v1, vectores JSON/binario/SAS y codecs Dart/C#.
- [x] Identidad RSA persistente, fingerprint y firma de desafío en ambas plataformas.
- [x] SAS de seis dígitos equivalente y almacenamiento local de pins.
- [x] Constructores y validadores hello v1 con nonce CSPRNG y binding TLS.
- [x] Validación pair_begin, certificado X.509, vigencia, RSA >=2048, fingerprint y firma en ambas plataformas.
- [x] Máquina de aprobación mutua: no persiste pin hasta confirmación local y remota.
- [x] Gate de sesión: bloquea chat, transferencias y frames binarios antes del pairing completo.
- [ ] Validar TLS y pairing extremo a extremo en Android y Windows.
- [ ] Aprobar icono y completar pantallas Figma.

## P1: conectividad
- [x] Primitivas TCP/TLS y discovery LAN UDP broadcast.
- [x] Reader/writer Dart tolerante a fragmentación y concatenación TCP.
- [ ] Integrar hello/pair_begin/pair_confirm/pair_result sobre sockets TLS.
- [ ] Conectar pinning al callback TLS y bloquear certificados cambiados.
- [ ] Integrar discovery y listeners en ambas interfaces.
- [ ] Añadir conexión manual IP:puerto y QR.
- [ ] Selector de archivos y permisos.

## P2: MVP
- [ ] Emparejar Android y Windows en LAN/hotspot.
- [ ] Enviar y recibir foto en ambas direcciones.
- [ ] Progreso, cancelación básica y verificación SHA-256.
- [ ] Pruebas físicas en Wi-Fi y hotspots.

## P3: producto
- [ ] Chat e historial local.
- [ ] Colas, carpetas, conflictos y recuperación.
- [ ] Pausa/reanudación segura.
- [ ] Diagnóstico, instaladores y releases.
