# Seguridad y privacidad

Estado: política de diseño v1. La seguridad real depende de implementación, bibliotecas, almacenamiento de claves y pruebas adversariales. Esto no equivale a una auditoría.

## Modelo de confianza
La LAN y los hotspots no son confiables por defecto. Cualquier dispositivo puede anunciarse, enviar datos malformados o intentar suplantar otro peer. Discovery nunca constituye autenticación.

## Identidad y canal
- Cada instalación tendrá identidad criptográfica persistente y clave privada no exportable cuando la plataforma lo permita.
- TLS 1.2 mínimo; TLS 1.3 cuando esté disponible y se negocie de forma segura.
- Autenticación mutua TLS con certificados locales autofirmados por instalación. No se consideran confiables por una CA pública.
- La identidad del peer se deriva de SHA-256 del certificado público DER.
- En primer contacto, ambos extremos muestran un código SAS corto derivado de las huellas de ambos certificados ordenadas lexicográficamente y del nonce de sesión.
- Los usuarios comparan que ambos dispositivos muestran el mismo código y confirman explícitamente en ambos lados.
- Si el código no coincide, cancelar. No permitir omitir la verificación inicial.
- Tras confirmar, guardar la huella remota como pin local. En contactos futuros, un cambio inesperado bloquea la conexión y exige volver a emparejar explícitamente.
- Nunca degradar a TCP sin TLS.

## Compatibilidad
- TLS 1.2 mínimo para cubrir Android 8 y Windows objetivo.
- No exigir TLS 1.3 ni algoritmos sin soporte consistente en Android API 26 y .NET Framework 4.8.
- Dejar la selección de suites al stack TLS del sistema operativo.
- No implementar criptografía propia.
- Fijar biblioteca y formato de certificado tras una prueba real Android↔Windows. Generación de certificados y comparación SAS requieren pruebas específicas.

## Emparejamiento y revocación
- Mostrar nombre, plataforma y huella abreviada antes de confirmar.
- Confirmación visual en ambos extremos.
- Guardar confianza localmente.
- Revocar elimina el pin local y cierra sesiones activas.
- El siguiente contacto requiere nueva comparación.
- Cambio de certificado conocido se trata como posible suplantación, no como actualización automática.

## Transferencias seguras
- No aceptar archivos automáticamente.
- Validar tamaño, nombre, espacio, permisos y destino antes de aceptar.
- Tratar nombre y MIME remotos como datos no confiables.
- Eliminar separadores de ruta, controles, nombres reservados y nombres vacíos.
- Escribir en directorio temporal privado con nombre generado por la app.
- Calcular SHA-256 durante escritura y comparar al final.
- Publicar solo tras hash coincidente.
- Ante cancelación, desconexión o error, nunca marcar como completado.
- No abrir ni ejecutar archivos recibidos automáticamente.
- No seguir enlaces simbólicos ni permitir path traversal.

## Límites y resistencia
- Comprobar límites antes de asignar memoria.
- Limitar JSON, chats, ofertas pendientes, conexiones y transferencias concurrentes.
- Aplicar timeout de handshake, lectura e inactividad.
- Manejar backpressure y streaming.
- No confiar en que TCP entregue frames completos.
- No registrar contenido, claves, códigos SAS ni rutas sensibles.
- Errores remotos genéricos y acotados.

## Almacenamiento y privacidad
- Claves privadas en Android Keystore y Windows CNG/DPAPI cuando sea viable.
- Si se requiere exportar una clave, protegerla con almacenamiento seguro de plataforma y documentar el riesgo.
- SQLite almacena metadatos mínimos, no contenido binario.
- No se requiere cuenta, correo, teléfono, GPS, nube ni backend.
- Anuncios contienen datos mínimos. Historial y archivos permanecen locales.
- Sin telemetría remota por defecto.

## Pruebas obligatorias
Peer desconocido, revocado, certificado cambiado, SAS distinto, confirmación cancelada, certificado inválido, frame oversized, JSON malformado, chunks fuera de orden, path traversal, Unicode confuso, disco lleno, permisos denegados, cancelación, desconexión, hash incorrecto y flood de discovery.

## Bloqueo antes de producción
TLS mutuo y SAS entre Android API 26+ y Windows 10/.NET 4.8 deben probarse. No afirmar seguridad completa ni publicar transferencias reales antes de pruebas de interoperabilidad, revisión de dependencias y pruebas adversariales.
