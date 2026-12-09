# Estado actual

Fecha: 2026-12-09

## Estado
La rama foundation/initial-spec contiene documentación, marca y esqueletos de ambas aplicaciones. La PR #1 sigue abierta hacia main. No hay todavía una versión de prueba funcional de transferencia entre dispositivos.

## Implementado en código
- Android: Flutter/Dart, pantalla inicial, codec de frames JSON/binarios y parser de frames completos.
- Android: generación de certificado RSA autofirmado, clave persistida con flutter_secure_storage, huella SHA-256 y firma del desafío de pairing.
- Android: cálculo SAS de seis dígitos con vector de prueba.
- Windows: WPF .NET Framework 4.8, codec de frames, lectura exacta, encoder binario y validación JSON.
- Windows: identidad RSA persistida como PFX protegido por DPAPI, huella y firma de desafío.
- Windows: cálculo SAS equivalente.
- Vectores byte-exactos compartidos para JSON, binario y SAS.
- Tests Flutter de framing y SAS.
- CI para análisis/tests Flutter, APK debug y build WPF.
- Marca SVG, iconos y exportación PNG/ICO.

## Validación
- Una compilación WPF anterior fue exitosa antes de incluir los últimos módulos de identidad/SAS; el último intento detectó una referencia de proyecto faltante, ya corregida.
- Android CI falló por conflicto de versiones de PointyCastle; se alineó la dependencia y se está validando otra vez.
- No existe todavía listener TCP, TLS en funcionamiento, discovery UDP, pairing UI, chat de red ni transferencia de archivos.
- No hay APK ni instalador verificados.
- TLS, firma, SAS y pins aún no han pasado pruebas de interoperabilidad Android API 26+ ↔ Windows 10/.NET 4.8.
- No hay pruebas en equipos reales.

## Siguiente etapa
Conseguir CI verde de ambas plataformas. Luego implementar transporte TLS, discovery, confirmación visual de pairing y el flujo de transferencia de una foto con SHA-256.
