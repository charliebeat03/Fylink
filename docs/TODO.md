# TODO priorizado

## P0: fundación
- [x] Crear repositorio, identidad visual inicial y documentación.
- [x] Generar y verificar PNG/ICO de marca.
- [x] Definir protocolo v1, framing, mensajes y límites.
- [x] Definir política de identidad, TLS, SAS y pinning.
- [x] Crear esqueletos Flutter y WPF.
- [x] Implementar codecs iniciales Dart y C# para JSON y frames binarios.
- [x] Añadir vectores compartidos JSON, binario y SAS.
- [x] Implementar generación de identidad RSA en Android y Windows.
- [x] Implementar fingerprint y firma del desafío en ambas plataformas.
- [x] Implementar cálculo SAS equivalente y test Dart.
- [x] Conseguir CI verde Android (analyze, tests y APK) en workflow 48219332938.
- [x] Conseguir CI verde Windows con identidad y SAS en workflow 48219332938.
- [ ] Validar TLS y pairing entre plataformas.
- [ ] Aprobar icono, revisar nombre y definir licencia.
- [ ] Completar pantallas y estados de Figma.

## P1: conectividad
- [x] Añadir primitivas TCP/TLS 1.2+ en Android y Windows.\n- [ ] Integrar handshake de aplicación y validación/pinning de certificados sobre TLS.
- [ ] Implementar pins persistentes y revocación.
- [x] Añadir primitivas UDP broadcast en Android y Windows.\n- [ ] Integrar discovery en UI y fallback manual/QR.
- [ ] Crear flujo de pairing con SAS y confirmación en ambos extremos.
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
