# Android

## Stack
Flutter/Dart + Kotlin Platform Channels. Mínimo Android 8.0 (API 26).

## Módulos previstos
- Dispositivos cercanos y emparejados.
- Chat y transferencias.
- Selector y almacenamiento de archivos.
- SQLite local.
- Permisos y conectividad.
- Recepción segura.
- Diagnóstico y hotspot.

## Hotspot
Investigar WifiManager.startLocalOnlyHotspot() y distinguirlo del tethering con Internet. Verificar permisos, límites por fabricante y conectividad real. Incluir instrucciones manuales cuando el sistema no permita automatizar el escenario deseado.

## Permisos
Diseñar permisos por versión Android. Android 13+ introduce NEARBY_WIFI_DEVICES para ciertos usos; versiones anteriores pueden requerir ubicación para determinadas operaciones Wi-Fi. Solicitar solo lo necesario y explicar su uso.

## Segundo plano
No asumir que sockets/transferencias sobreviven indefinidamente. Evaluar foreground service y notificaciones persistentes conforme a las restricciones de Android.
