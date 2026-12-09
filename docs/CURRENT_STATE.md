# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene documentación, marca y esqueletos de ambas aplicaciones. La PR #1 sigue abierta hacia main. No hay todavía una versión de prueba funcional de transferencia entre dispositivos.

## Implementado en código
- Android: Flutter/Dart, pantalla inicial, codec de frames JSON/binarios y parser de frames completos.
- Android: identidad RSA persistente, huella SHA-256 y firma del desafío de pairing.
- Android: cálculo SAS de seis dígitos con vector de prueba.
- Android: primitiva TCP/TLS con listener y conexión saliente; la validación del certificado queda delegada al flujo de pairing.
- Windows: WPF .NET Framework 4.8, codec de frames, lectura exacta, encoder binario y validación JSON.
- Windows: identidad RSA persistente protegida con DPAPI, huella y firma de desafío.
- Windows: cálculo SAS equivalente.
- Windows: primitiva TCP/TLS 1.2 con listener y conexión saliente; el cliente exige callback explícito de validación del certificado.
- Vectores byte-exactos compartidos para JSON, binario y SAS.
- Tests Flutter de framing y SAS.
- CI: análisis, tests y compilación APK debug de Android; compilación WPF y artefactos de ambas plataformas.

## Validación
- Workflow 48219332938: Android analyze, unit tests, debug APK y subida de artefacto completados correctamente.
- Workflow 48219332938: compilación WPF y subida de artefacto completadas correctamente.
- El transporte TLS recién añadido aún debe pasar CI y pruebas de interoperabilidad.
- No existe todavía discovery UDP/mDNS, pin store, pairing UI, chat de red ni transferencia de archivos.
- No hay pruebas en equipos reales ni transferencia Android ↔ Windows verificada.

## Siguiente etapa
Completar handshake de aplicación y validación/pinning de certificados sobre TLS, implementar discovery UDP con fallback manual y conectar ambos motores a la interfaz. Después implementar recepción y envío de archivos por streaming con SHA-256.
