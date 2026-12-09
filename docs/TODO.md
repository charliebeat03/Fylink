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
- [x] Implementar almacenamiento local de pins en Android y Windows.
- [x] Implementar constructores hello v1 con nonce CSPRNG y validación del hello Android.
- [x] Incluir PeerPinStore y PairingHandshake en el proyecto WPF.
- [x] CI verde en workflow 48237609488 para el estado anterior a hello.
- [ ] Validar TLS y pairing entre plataformas.
- [ ] Aprobar icono, revisar nombre y definir licencia.
- [ ] Completar pantallas y estados de Figma.

## P1: conectividad
- [x] Añadir primitivas TCP/TLS en Android y Windows.
- [x] Añadir discovery UDP broadcast en Android y Windows.
- [x] Añadir lector/escritor de frames Dart tolerante a lecturas TCP fragmentadas y frames concatenados.
- [ ] Intercambiar hello/pair_begin automáticamente por TLS.
- [ ] Implementar verificación de firma cliente también en Android.
- [ ] Conectar pins a la validación TLS y al resultado del pairing.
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
