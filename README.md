# Fylink

**Transferencia local, directa y privada entre Android y Windows.**

Fylink está diseñado para descubrir dispositivos cercanos, emparejarlos y transferir archivos entre Android y Windows mediante Wi-Fi local o un punto de acceso creado por uno de los equipos. El uso normal no depende de Internet, cuentas, nube ni servidores externos.

> **Estado:** primera iteración de las aplicaciones creada. Las interfaces y los codecs iniciales existen, pero discovery, emparejamiento TLS y transferencia real siguen en desarrollo. Los artefactos de CI no deben considerarse una versión funcional para transferir archivos hasta que se complete el MVP.

## Plataformas objetivo
- **Android 8.0 (API 26+)**: Flutter/Dart, con integración Kotlin para capacidades nativas.
- **Windows 10/11**: C# WPF sobre .NET Framework 4.8.

## Funcionalidades previstas
- Descubrimiento de varios dispositivos en la red local.
- Emparejamiento explícito y seguro.
- Chats locales por dispositivo.
- Envío y recepción de archivos de cualquier tipo.
- Progreso, cancelación y verificación SHA-256.
- Hotspot Android o Windows cuando el sistema lo permita.
- Alternativas por QR/código e IP manual.
- Historial y configuración almacenados localmente.

## Primer hito funcional
Conectar Android y Windows en LAN/hotspot y enviar una foto en ambas direcciones, mostrando progreso y verificando SHA-256.

## Estructura
- `apps/android/`: cliente Flutter y adaptadores Android.
- `apps/windows/`: cliente WPF.
- `assets/brand/`: identidad visual vectorial y generador de recursos.
- `assets/icons/`: iconos SVG de interfaz.
- `docs/`: requisitos, arquitectura, protocolo, seguridad, pruebas y continuidad.
- `tools/`: utilidades de generación y validación.
- `.github/workflows/`: generación de marca y builds automatizados.

## Desarrollo local

### Android
Consulta [apps/android/README.md](apps/android/README.md). Requiere Flutter estable y Android SDK. El mínimo de Android es API 26.

### Windows
Consulta [apps/windows/README.md](apps/windows/README.md). Requiere Visual Studio con desarrollo de escritorio .NET o MSBuild y targeting pack de .NET Framework 4.8.

## Documentación de continuidad
Antes de cada iteración, revisar:
1. [Estado actual](docs/CURRENT_STATE.md)
2. [TODO](docs/TODO.md)
3. [Decisiones](docs/DECISIONS.md)
4. [Registro de iteraciones](docs/ITERATION_LOG.md)
5. [Arquitectura](docs/ARCHITECTURE.md)
6. [Protocolo v1](docs/NETWORK_PROTOCOL.md)
7. [Seguridad](docs/SECURITY.md)

## Principios
- Offline-first y peer-to-peer.
- Seguridad desde el diseño.
- Bajo consumo de recursos.
- Dependencias gratuitas y mantenibles siempre que sea posible.
- Ninguna prueba se marca como superada si no se ha ejecutado y registrado.
- Cambios importantes actualizan documentación y registro de iteración.

## Licencia
Pendiente de decidir antes de la primera distribución pública.
