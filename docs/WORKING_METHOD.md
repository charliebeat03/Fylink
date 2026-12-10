# Forma de trabajo de Fylink

Este documento conserva el método de trabajo acordado para que el desarrollo pueda continuar entre conversaciones sin perder decisiones ni repetir trabajo.

## Ritmo de trabajo
1. Trabajar directamente en la rama `foundation/initial-spec` y en la PR #1 hacia `main`.
2. Ejecutar bloques de 2 o 3 iteraciones técnicas antes de enviar una actualización normal. Interrumpir ese ritmo solo si hace falta una decisión, confirmación o prueba del usuario, o si aparece un bloqueo importante.
3. No enviar mensajes de progreso vacíos. Cada actualización debe resumir cambios reales, archivos/áreas tocadas, pruebas y lo que sigue.
4. No pedir al usuario que descargue o pruebe versiones intermedias. No entregar APK, EXE ni enlaces de artefactos hasta que Android y Windows tengan un flujo de transferencia funcional de extremo a extremo.
5. No afirmar pruebas físicas ni interoperabilidad real si no se han ejecutado en dispositivos físicos. Diferenciar siempre pruebas unitarias, compilación CI y pruebas reales entre equipos.
6. No fusionar la PR hasta que el MVP esté implementado, CI esté verde y las pruebas cruzadas necesarias hayan sido completadas. El usuario autorizó la fusión al terminar, no antes.

## Ciclo obligatorio por iteración
1. Leer el estado, TODO, registro de iteraciones, decisiones y los archivos afectados antes de editar.
2. Implementar una unidad coherente de funcionalidad, evitando commits diminutos que cancelen repetidamente CI.
3. Añadir o actualizar pruebas automatizadas que cubran éxito, rechazo, errores y límites relevantes.
4. Actualizar documentación en el mismo lote: `CURRENT_STATE.md`, `TODO.md`, `ITERATION_LOG.md` y el documento técnico correspondiente. Registrar también decisiones nuevas en `DECISIONS.md`.
5. Crear un commit identificable en la rama de trabajo y comprobar que la PR apunta al commit esperado.
6. Revisar GitHub Actions hasta que termine. Si falla, leer los logs, corregir la causa y volver a ejecutar. Una cancelación por concurrencia no se clasifica como fallo de código.

## Prioridades de calidad
- Seguridad antes de conveniencia: discovery es no confiable; el pin solo se guarda después de confirmación bilateral; ningún dato de aplicación ni frame binario pasa antes de paired.
- Transferencia en streaming: no cargar archivos completos en memoria; validar nombre, tamaño, secuencia, offset, espacio disponible y SHA-256 antes de publicar el archivo.
- UI clara para personas no técnicas, con alternativa de conexión manual si broadcast no funciona.
- Mantener el producto gratuito y local: sin backend remoto, nube, cuentas ni servicios de pago para el funcionamiento normal.

## Formato de las actualizaciones al usuario
- Informar tras 2-3 iteraciones, salvo bloqueo o verificación requerida.
- Incluir qué se implementó, qué pruebas pasaron/fallaron, estado real de CI, limitaciones aún existentes y las próximas iteraciones.
- No presentar planes como trabajo terminado ni confundir componentes aislados con integración real.
