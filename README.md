# Fylink

**Transferencia local, directa y privada entre Android y Windows.**

Fylink permite descubrir dispositivos cercanos, emparejarlos y transferir archivos entre Android y Windows a través de una red Wi-Fi local o un punto de acceso creado por uno de los equipos. El funcionamiento normal no depende de Internet, cuentas, nube ni servidores externos.

> **Estado actual:** fase de fundación y especificación. Este repositorio acaba de inicializarse; todavía no contiene una aplicación funcional ni instaladores.

## Plataformas objetivo

- **Android 8.0 (API 26) o posterior:** Flutter/Dart, con integración Kotlin para capacidades nativas.
- **Windows 10 y Windows 11:** C# y WPF. La línea base propuesta es .NET Framework 4.8 por compatibilidad amplia, con bibliotecas compartidas en .NET Standard 2.0 cuando sea apropiado.

## Funcionalidades previstas

- Descubrimiento de varios dispositivos en la red local.
- Emparejamiento explícito y seguro.
- Chats locales por dispositivo.
- Envío y recepción de archivos de cualquier tipo.
- Transferencias simultáneas, progreso, cancelación y recuperación.
- Hotspot Android o Windows cuando el sistema lo permita.
- Alternativas QR/código e IP manual cuando el descubrimiento automático no funcione.
- Historial y configuración almacenados localmente.

## Primer hito funcional

Conectar Android y Windows en una LAN/hotspot y enviar una foto en ambas direcciones, mostrando progreso y verificando integridad mediante SHA-256.

## Estructura prevista

- `android/`: cliente Flutter y adaptadores Android.
- `windows/`: cliente WPF.
- `shared/`: especificaciones y contratos interoperables.
- `assets/brand/`: identidad visual vectorial.
- `docs/`: requisitos, arquitectura, protocolo, seguridad, pruebas y continuidad.
- `tools/`: utilidades de generación y validación de recursos.

## Documentación de continuidad

Antes de cada iteración, revisar:

1. [Estado actual](docs/CURRENT_STATE.md)
2. [TODO](docs/TODO.md)
3. [Decisiones](docs/DECISIONS.md)
4. [Registro de iteraciones](docs/ITERATION_LOG.md)
5. [Arquitectura](docs/ARCHITECTURE.md)

## Identidad visual

El nombre del producto es **Fylink**. La primera dirección visual utiliza navy profundo con acentos azul eléctrico y menta. El recurso maestro se mantiene en SVG para poder escalarlo sin pérdida. Las variantes raster para Android y Windows se generarán desde ese vector y se documentarán en [la guía de marca](assets/brand/README.md).

## Principios

- Offline-first y peer-to-peer.
- Seguridad desde el diseño.
- Bajo consumo de recursos.
- Dependencias gratuitas y mantenibles siempre que sea posible.
- Ninguna prueba se marca como superada si no se ha ejecutado y registrado.
- Los cambios importantes deben actualizar documentación y registro de iteración.

## Licencia

Pendiente de decidir antes de la primera distribución pública.
