# Fylink - lista de aceptación en dispositivos reales

Este checklist cierra la validación del MVP. Los tests automatizados de cada plataforma no sustituyen una transferencia real entre Android y Windows.

## Preparación
- Android con API 26 o superior y Windows 10/11 con la app Fylink.
- Ambos equipos conectados a la misma Wi-Fi o al hotspot de uno de ellos.
- Permitir el acceso de Fylink a la red local.
- Mantener ambas apps abiertas durante la primera prueba.

## Emparejamiento
- [ ] Los equipos se descubren automáticamente.
- [ ] Los dos muestran el mismo código de seguridad (SAS).
- [ ] Rechazar un código distinto no abre la sesión.
- [ ] Si el descubrimiento falla, conectar por IP manual usando el puerto TCP 43821.

## Transferencias principales
- [ ] Android → Windows: enviar una foto pequeña; aceptar en Windows y elegir carpeta.
- [ ] Windows → Android: enviar la misma foto; aceptar en Android y elegir carpeta.
- [ ] Repetir en ambas direcciones con un archivo de al menos 50 MB.
- [ ] Transferir un archivo vacío.
- [ ] El progreso avanza y la UI termina con estado completado.
- [ ] El archivo recibido tiene el mismo tamaño y SHA-256 que el original.
- [ ] Un nombre de archivo incompatible/reservado se rechaza de forma segura.

## Rechazo y desconexión
- [ ] Rechazar una oferta no guarda ningún archivo.
- [ ] Desconectar la Wi-Fi durante una transferencia no deja un archivo final incompleto.
- [ ] La sesión puede cerrarse y volver a emparejarse después de una desconexión.
- [ ] La app sigue respondiendo después de una transferencia fallida.

## Evidencia que debe anotarse
- Modelo y versión Android.
- Versión de Windows.
- Tipo de red usada (router o hotspot).
- Dirección de transferencia, tamaño y resultado.
- Mensaje de error exacto si una prueba falla.

No marcar el MVP como validado físicamente hasta completar las dos direcciones y comprobar tamaño/hash.
