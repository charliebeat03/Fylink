# TODO priorizado

## P0: fundación
- [x] Crear repositorio, identidad visual inicial y documentación.
- [x] Generar y verificar PNG/ICO de marca.
- [x] Definir protocolo v1, framing, mensajes y límites.
- [x] Definir política de identidad, TLS, SAS y pinning.
- [x] Crear esqueletos Flutter y WPF.
- [x] Implementar codecs Dart y C# para frames JSON y binarios.
- [x] Añadir vectores compartidos JSON, binario y SAS.
- [x] Implementar identidad RSA, fingerprint y firma de desafío en ambas plataformas.
- [x] Implementar cálculo SAS equivalente.
- [x] Implementar almacenamiento local de pins: secure storage en Android y DPAPI en Windows.
- [x] CI verde Android y Windows en workflow 48222307137.
- [ ] Validar TLS y pairing entre plataformas.
- [ ] Aprobar icono, revisar nombre y definir licencia.
- [ ] Completar pantallas y estados de Figma.

## P1: conectividad
- [x] Añadir primitivas TCP/TLS en Android y Windows.
- [x] Añadir discovery UDP broadcast en Android y Windows.
- [x] Añadir lector/escritor de frames Dart que tolera lecturas TCP fragmentadas y frames concatenados.
- [ ] Implementar handshake, validación de certificados y pinning persistente conectado al transporte.
- [ ] Integrar discovery y listeners en ambas interfaces.
- [ ] Añadir fallback manual IP:puerto y QR.
- [ ] Implementar pairing con confirmación SAS en ambos extremos.
- [ ] Integrar selector de archivos y permisos.

## P2: MVP
- [ ] Emparejar Android y Windows.
- [ ] Enviar y recibir foto en ambas direcciones.
- [ ] Mostrar progreso y verificar SHA-256.
- [ ] Probar Wi-Fi y hotspots Android/Windows.

## P3: producto
- [ ] Chats e historial local.
- [ ] Cola, carpetas, conflictos y recuperación.
- [ ] Pausa/reanudación segura.
- [ ] Diagnóstico y releases instalables.
