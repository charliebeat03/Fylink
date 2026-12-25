# Visión del producto

Fylink conecta Android y Windows mediante una red local, incluso cuando uno de los equipos crea el punto de acceso. Permite descubrir dispositivos, emparejarlos, conversar localmente y transferir archivos directamente.

## Promesa central
Mover contenido entre dispositivos cercanos sin depender de Internet, nube, cuentas ni servidores externos.

## Experiencia
1. Abrir Fylink en ambos equipos.
2. Detectar el peer o conectarlo mediante QR/código/IP.
3. Confirmar el emparejamiento.
4. Abrir un chat local por dispositivo.
5. Enviar mensajes y archivos con estados visibles.
6. Mantener un historial local en cada equipo.

## Límites
- El chat no es una mensajería cloud: los mensajes se entregan cuando el peer está accesible.
- El descubrimiento automático puede fallar por aislamiento de clientes o multicast bloqueado; debe existir fallback.
- La velocidad depende del hardware y de las condiciones de red.
- No se ofrece acceso remoto por Internet en el alcance inicial.

## No objetivos del MVP
Sincronización cloud, cuentas, relay remoto, pagos ni almacenamiento centralizado.
