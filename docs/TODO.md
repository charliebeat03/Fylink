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
- [x] Implementar constructores y validadores hello v1.
- [x] Implementar validación de pair_begin y prueba RSA-SHA256 en Android y Windows.
- [x] CI verde en workflow 48238856181 para la iteración 9.
- [ ] Validar TLS y pairing entre plataformas.
- [ ] Aprobar icono, revisar nombre y definir licencia.
- [ ] Completar pantallas y estados de Figma.

## P1: conectividad
- [x] Añadir primitivas TCP/TLS en Android y Windows.
- [x] Añadir discovery LAN UDP broadcast en Android y Windows.
- [x] Añadir lector/escritor de frames Dart tolerante a lecturas TCP fragmentadas y frames concatenados.
- [x] Validar hello y certificado remoto observado en TLS.
- [x] Validar pair_begin, certificado X.509, vigencia, huella y firma de posesión en ambas plataformas.
- [ ] Intercambiar hello/pair_begin automáticamente por TLS.
- [ ] Conectar pins a la validación TLS y al resultado del pairing.
- [ ] Integrar discovery y listeners en ambas interfaces.
- [ ] Añadir fallback manual IP:puerto y QR.
- [ ] Implementar pairing con confirmación SAS bilateral y persistencia posterior a ambas confirmaciones.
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
