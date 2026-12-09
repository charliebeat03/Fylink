# TODO priorizado

## P0: fundación y protocolo
- [x] Crear repositorio y primer commit.
- [x] Confirmar nombre Fylink.
- [x] Crear dirección visual SVG e iconos iniciales.
- [x] Añadir exportación PNG/ICO y workflow.
- [x] Ejecutar workflow y verificar PNG/ICO.
- [x] Definir framing TCP, límites y tipos de frame v1.
- [x] Definir mensajes de sesión, pairing, chat y transferencia.
- [x] Definir política de identidad, TLS mutuo, SAS y pinning como diseño.
- [x] Definir códigos de error y ejemplos.
- [x] Crear esqueletos iniciales Flutter y WPF.
- [x] Implementar codificadores iniciales de frames Dart y C#.
- [x] Añadir workflow de build y tests Android/WPF.
- [ ] Ejecutar y corregir builds de ambas plataformas.
- [ ] Probar TLS mutuo y SAS Android API 26+ ↔ Windows 10/.NET 4.8.
- [ ] Aprobar icono y revisar colisiones de marca.
- [ ] Completar pantallas/estados de Figma.
- [ ] Definir licencia.

## P1: base técnica
- [ ] Completar parser/serializador simétrico con vectores compartidos.
- [ ] Implementar identidad local y almacenamiento seguro.
- [ ] Implementar discovery UDP y fallback manual/QR.
- [ ] Implementar sesión TLS y emparejamiento visual.
- [ ] Conectar selector de archivos y permisos.

## P2: primer MVP
- [ ] Emparejar Android y Windows.
- [ ] Enviar foto Android→Windows.
- [ ] Enviar foto Windows→Android.
- [ ] Mostrar progreso y verificar SHA-256.
- [ ] Probar hotspot Android y Windows.

## P3: producto
- [ ] Chats, mensajes e historial.
- [ ] Cola y concurrencia.
- [ ] Carpetas, conflictos y recuperación.
- [ ] Pausa/reanudación segura.
- [ ] Diagnóstico y releases instalables.
