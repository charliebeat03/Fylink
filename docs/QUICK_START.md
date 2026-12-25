# Guía rápida de Fylink

## Antes de empezar
- Android 8.0 (API 26) o superior.
- Windows 10/11 con .NET Framework 4.8.
- Ambos equipos conectados a la misma red Wi-Fi o a un hotspot creado por uno de ellos.
- No hace falta Internet, cuenta ni servidor.

## Primera conexión
1. Abre Fylink en ambos equipos y pulsa **Buscar dispositivos**.
2. Si aparece el otro equipo, selecciónalo y pulsa **Conectar**.
3. Compara en ambas pantallas el código de seis cifras.
4. Acepta únicamente si los códigos coinciden y reconoces el equipo.
5. Cuando el emparejamiento termine, aparecerá en la lista de sesiones seguras.

## Enviar un archivo
1. En el equipo emisor, pulsa **Enviar** o **Enviar archivos** en la sesión correspondiente.
2. Selecciona un archivo.
3. En el equipo receptor, pulsa **Recibir archivo** antes de que expire la espera de 45 segundos.
4. Comprueba el nombre y tamaño, acepta y elige la carpeta de destino.
5. Espera a que termine la transferencia. El archivo solo se publica después de verificar su tamaño y SHA-256.

## Conexión manual
Si el broadcast no descubre el otro equipo, introduce su IP y el puerto TCP 43821 en la conexión manual. La conexión sigue realizando el mismo emparejamiento TLS y la comparación SAS; conocer la IP no concede confianza.

## Límites del MVP
- Una transferencia activa por sesión.
- Un archivo por operación.
- Para recibir, el usuario debe pulsar Recibir en el otro equipo.
- Todavía no hay QR, carpetas completas, colas, pausa/reanudación ni cancelación dentro de una transferencia.
- La prueba automatizada verifica el protocolo por separado en Dart y C#; la interoperabilidad física Android↔Windows debe comprobarse en una red real antes de publicar una versión estable.

## Si los equipos se encuentran, pero no conectan
El descubrimiento usa UDP 43822, mientras que el emparejamiento abre TCP/TLS por el puerto 43821. Que un equipo aparezca en la lista no significa que Windows permita la conexión TCP.

- Comprueba que ambos equipos están en la misma red y que Windows permite Fylink en el firewall de red privada.
- Si el aviso del firewall no aparece, permite conexiones entrantes TCP 43821 y UDP 43822 para Fylink en redes privadas.
- Desactiva temporalmente VPN o aislamiento de clientes del punto de acceso.
- Prueba la IP local del equipo remoto con el puerto 43821.
- No aceptes una conexión si el código SAS no coincide.