# TODO priorizado

## P0: fundación y protocolo
- [x] Crear repositorio, identidad visual inicial y documentación.
- [x] Generar y verificar PNG/ICO de marca.
- [x] Definir protocolo v1: framing, mensajes, límites y discovery.
- [x] Definir diseño de seguridad: TLS mutuo, SAS y pinning.
- [x] Añadir códigos de error, ejemplos y vectores byte-exactos.
- [x] Crear esqueletos iniciales Flutter y WPF.
- [x] Implementar codecs iniciales Dart y C#.
- [x] Añadir tests Flutter para vectores JSON/binarios y mensajes inválidos.
- [x] Añadir CI para análisis/tests Flutter, APK debug y build WPF.
- [x] Conseguir build WPF exitoso en CI con el codec C# actual.
- [ ] Conseguir análisis, tests y APK Android exitosos en CI.
- [ ] Validar TLS y SAS Android API 26+ ↔ Windows 10/.NET 4.8.
- [ ] Aprobar icono, revisar nombre y definir licencia.
- [ ] Completar pantallas y estados de Figma.

## P1: base técnica
- [ ] Completar parser/serializador simétrico con vectores compartidos.
- [ ] Implementar identidad local y almacenamiento seguro.
- [ ] Implementar discovery UDP y fallback manual/QR.
- [ ] Implementar sesión TLS y emparejamiento visual.
- [ ] Conectar selector de archivos y permisos.

## P2: primer MVP
- [ ] Emparejar Android y Windows.
- [ ] Enviar foto en ambas direcciones.
- [ ] Mostrar progreso y verificar SHA-256.
- [ ] Probar hotspot Android y Windows.

## P3: producto
- [ ] Chats, historial, cola y concurrencia.
- [ ] Carpetas, conflictos, cancelación y recuperación.
- [ ] Pausa/reanudación segura.
- [ ] Diagnóstico y releases instalables.
