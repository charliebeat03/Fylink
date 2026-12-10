# Requisitos

## Confirmados
- Nombre: Fylink.
- Android 8.0+ (API 26).
- Windows 10 y Windows 11.
- Android con Flutter/Dart; Kotlin para adaptaciones nativas.
- Windows con C# y WPF; evaluar .NET Framework 4.8 como base de compatibilidad.
- Wi-Fi local, hotspot Android o hotspot Windows.
- Operación normal sin Internet.
- Varios dispositivos conectados.
- Chats locales y transferencias dentro de ellos.
- Entregables objetivo: APK e instalador Windows.

## Funcionales
- FR-01 Identidad local persistente por instalación.
- FR-02 Descubrir y mostrar peers cercanos.
- FR-03 Emparejar con confirmación explícita.
- FR-04 Conectar por QR/código o IP manual como alternativa.
- FR-05 Renombrar dispositivo y configurar avatar.
- FR-06 Chat local por peer.
- FR-07 Enviar/recibir mensajes cuando el peer esté conectado.
- FR-08 Enviar/recibir archivos y carpetas.
- FR-09 Mostrar progreso, velocidad y estados.
- FR-10 Cancelar transferencias y diseñar soporte posterior de pausa/reanudación.
- FR-11 Cola de transferencias concurrentes configurable.
- FR-12 Resolver nombres duplicados sin sobrescritura silenciosa.
- FR-13 Verificar integridad con SHA-256.
- FR-14 Historial local de peers, mensajes y transferencias.
- FR-15 Diagnóstico de conectividad y hotspot.

## No funcionales
- NFR-01 LAN-only en el modo normal.
- NFR-02 Streaming a disco, sin cargar archivos grandes completos en RAM.
- NFR-03 Canal cifrado y autenticado después del emparejamiento.
- NFR-04 Desconexiones no deben producir archivos finales corruptos.
- NFR-05 UI adaptable a móvil y escritorio.
- NFR-06 Consumo moderado de RAM, CPU y batería.
- NFR-07 Errores accionables y comprensibles.
- NFR-08 No registrar contenidos privados ni secretos.

## Criterios del primer hito
- Android y Windows se conectan por LAN/hotspot.
- Se emparejan con identidad visible.
- Se envía una foto en cada dirección.
- La UI muestra progreso y resultado.
- SHA-256 coincide en origen y destino.
- Una interrupción no presenta un archivo parcial como completado.
