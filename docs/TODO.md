# TODO priorizado

## P0: fundación y seguridad
- [x] Repositorio, documentación, marca inicial y scaffolds.
- [x] Protocolo v1, vectores JSON/binario/SAS y codecs Dart/C#.
- [x] Identidad RSA persistente, fingerprint y firma de desafío en ambas plataformas.
- [x] SAS de seis dígitos equivalente y almacenamiento local de pins.
- [x] Constructores y validadores hello v1 con nonce CSPRNG y binding TLS.
- [x] Validación pair_begin, certificado X.509, vigencia, RSA >=2048, fingerprint y firma en ambas plataformas.
- [x] Máquina de aprobación mutua y gate de sesión como componentes aislados.
- [x] Corregir verificación RSA Android: SubjectPublicKeyInfo hexadecimal, modulus/exponente y firma RSA-SHA256/PKCS#1.
- [x] Contrato de metadatos obligatorio en pair_begin.
- [x] UUID persistente independiente del fingerprint en ambas plataformas, base para detectar rotación de certificados.
- [x] Integrar handshake y pinning con sockets TLS reales.
- [x] Integrar icono en APK Android y EXE Windows mediante CI.
- [ ] Aprobar visualmente la marca y completar pantallas Figma (límite de Figma Starter alcanzado).

## P1: conectividad
- [x] Primitivas TCP/TLS y discovery LAN UDP broadcast.
- [x] Reader/writer Dart tolerante a fragmentación y concatenación TCP.
- [x] Implementar coordinadores host/joiner `hello/pair_begin/pair_confirm/pair_result` sobre TLS en Dart y C#.
- [x] Aplicar pinning por deviceId y bloquear certificados cambiados.
- [x] Conectar coordinadores a listener/discovery Android y diálogos reales de aprobación.
- [x] Conectar listener/discovery y diálogos de aprobación a la interfaz Windows.
- [x] Añadir prueba loopback TLS host/joiner con aprobación bilateral y gates.
- [ ] Añadir pruebas loopback de rechazo, timeout, certificado alterado y errores de almacenamiento.
- [x] Integrar discovery y listener en la interfaz Android.
- [x] Integrar discovery, listener TLS y conexión manual IP:puerto en la interfaz Windows.
- [x] Añadir conexión manual IP:puerto en Android y Windows.
- [ ] Añadir conexión mediante QR.
- [x] Añadir errores por etapa y timeout TCP/TLS en Windows.
- [ ] Validar puertos TCP 43821/UDP 43822 y firewall en dispositivos reales.
- [x] Mostrar diagnóstico persistente y copiable al fallar conexión en Android.
- [x] Identificar etapa TCP/TLS o emparejamiento en Windows.
- [x] Añadir permisos Android de red local al manifiesto generado por CI.
- [ ] Validar compatibilidad de red en Android 8+ y multicast lock en equipos reales.

## P2: MVP
- [x] Mantener reader/writer de sesión activos después del pairing en Android; Windows conserva el stream TLS.
- [x] Contratos y validadores de mensajes de transferencia en Dart/C#.
- [x] Motor streaming con temporales, SHA-256, secuencia/offset y publicación tras verificación en Dart/C#.
- [x] Selector de archivos Android/Windows y confirmación de recepción.
- [x] Conectar motores de transferencia a UI y mostrar progreso básico.
- [ ] Cancelación segura de transferencias en curso.
- [x] Ejecutar test loopback C# en Windows CI (transferencia 700 KB y archivo vacío).
- [ ] Emparejar Android y Windows en LAN/hotspot.
- [ ] Enviar y recibir foto en ambas direcciones entre dispositivos físicos Android↔Windows.
- [x] Progreso y verificación SHA-256.
- [ ] Cancelación segura de transferencias en curso.
- [ ] Pruebas físicas en Wi-Fi y hotspots.

## P3: producto
- [ ] Historial local persistente.
- [x] Especificación de chat local v1 (docs/CHAT_PROTOCOL.md).
- [ ] Router único de frames y chat local funcional en Android/Windows.
- [ ] Persistencia local de mensajes y adjuntos en la conversación.
- [ ] Colas, carpetas, conflictos y recuperación.
- [ ] Pausa/reanudación segura.
- [x] Pantalla Ajustes Android con diagnóstico IPv4 y guía de conexión.
- [ ] Diagnóstico avanzado Windows.
- [ ] Chat local real, historial persistente y releases estables.

## Proceso
- [x] Cadencia de 2-3 iteraciones por actualización, documentación en cada lote y CI revisado antes de informar, registrada en `WORKING_METHOD.md`.
