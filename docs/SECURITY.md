# Seguridad y privacidad

Estado: política de diseño v1. La seguridad real depende de implementación, bibliotecas, almacenamiento de claves y pruebas adversariales. Esto no equivale a una auditoría.

## Modelo de confianza
La LAN y los hotspots no son confiables por defecto. Cualquier dispositivo puede anunciarse, enviar datos malformados o intentar suplantar otro peer. Discovery nunca constituye autenticación.

## Identidad y canal
- Cada instalación tiene un certificado autofirmado RSA-2048 persistente. La huella de identidad es SHA-256 del certificado DER completo.
- El servidor autentica su certificado durante TLS 1.2 o superior. TLS 1.3 se utiliza si ambos stacks lo negocian de forma segura.
- El cliente comprueba el pin guardado. En primer contacto, el certificado autofirmado se trata como candidato y no se permite transferir ni enviar contenido hasta completar el SAS.
- El cliente envía su certificado DER y una firma RSA-SHA256 PKCS#1 v1.5 de un desafío aleatorio dentro del canal TLS. El servidor valida la firma y la vigencia del certificado. Así se autentican ambos peers sin requerir certificado cliente durante el handshake TLS.
- El certificado anunciado por hello debe coincidir byte por byte con el certificado observado durante el handshake TLS.
- No se acepta conexión de un peer conocido si su certificado cambió. El usuario debe revocar y emparejar de nuevo explícitamente.
- Nunca degradar a TCP sin TLS.

## Código de seguridad compartido (SAS)
- El servidor genera un nonce criptográficamente aleatorio de 32 bytes por intento.
- Ambos extremos calculan SHA-256 de cada certificado DER.
- Ordenan lexicográficamente las dos huellas binarias de 32 bytes.
- Calculan SHA-256 sobre los bytes UTF-8 FYLINK-SAS-V1 || huellaMenor(32 bytes) || huellaMayor(32 bytes) || nonce(32 bytes).
- Interpretan los primeros cuatro bytes del digest como uint32 big-endian y calculan el resto módulo 1.000.000. Mostrar siempre seis dígitos con ceros iniciales.
- Ambos usuarios comparan el mismo código y confirman localmente. Si no coincide o cualquiera cancela, cerrar la sesión.
- Persistir ambos pins únicamente después de confirmación local en ambos extremos.

## Compatibilidad criptográfica
- TLS 1.2 mínimo para cubrir Android 8 y Windows objetivo.
- No exigir TLS 1.3 ni algoritmos sin soporte consistente en Android API 26 y .NET Framework 4.8.
- Dejar la selección de suites TLS al stack del sistema operativo.
- No implementar criptografía propia.
- Firma de desafío: RSA-2048 o superior, SHA-256 y PKCS#1 v1.5 para interoperabilidad con los stacks objetivo.
- Generación de certificados y firma deben probarse con vectores compartidos. El SAS tiene un vector compartido en docs/protocol/v1/vectors.json y una prueba Dart.

## Emparejamiento y revocación
- Implementado el almacenamiento local de pins: Android usa flutter_secure_storage y Windows protege el almacén con DPAPI CurrentUser. La capa de persistencia por sí sola no autoriza peers; solo debe llamarse después de confirmación local del SAS y confirmación remota.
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
- Android: guardar certificado y clave privada mediante Android Keystore/secure storage.
- Windows: proteger el PFX local con DPAPI CurrentUser.
- SQLite almacena metadatos mínimos, no contenido binario.
- No se requiere cuenta, correo, teléfono, GPS, nube ni backend.
- Anuncios contienen datos mínimos. Historial y archivos permanecen locales.
- Sin telemetría remota por defecto.

## Pruebas obligatorias
Peer desconocido, revocado, certificado cambiado, SAS distinto, confirmación cancelada, certificado inválido, firma falsa, frame oversized, JSON malformado, chunks fuera de orden, path traversal, Unicode confuso, disco lleno, permisos denegados, cancelación, desconexión, hash incorrecto y flood de discovery.

## Bloqueo antes de producción
TLS, firma del certificado cliente y SAS entre Android API 26+ y Windows 10/.NET 4.8 deben probarse. No afirmar seguridad completa ni publicar transferencias reales antes de pruebas de interoperabilidad, revisión de dependencias y pruebas adversariales.
