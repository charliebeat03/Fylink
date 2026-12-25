# Estado actual

Fecha: 2026-12-25

## Estado
La rama `foundation/initial-spec` contiene la base documental, visual y de red de Android y Windows. La PR #1 sigue abierta hacia `main`. La transferencia ya está conectada a controles básicos de Android y Windows: selección de archivo, recepción bajo consentimiento, elección de carpeta y progreso. La interoperabilidad Android↔Windows todavía no está probada en equipos reales. No entregar builds como versión lista para uso.

## Implementado
- Android Flutter: interfaz inicial, codec JSON/binario, identidad RSA persistente, SAS y transporte TCP/TLS.
- Android: discovery UDP broadcast, stream TCP y almacenamiento local seguro de peers.
- Android: construcción y validación de hello v1, nonce CSPRNG, certificado DER, fingerprint y binding TLS.
- Android: validación de pair_begin con X.509, vigencia, RSA >=2048, fingerprint y firma RSA-SHA256 PKCS#1.
- Android: UUID persistente de instalación independiente del fingerprint, con migración automática.
- Android: extracción de SubjectPublicKeyInfo DER desde hexadecimal según la API real de basic_utils, con comprobación de modulus y exponente.
- Android: PairingApproval exige confirmación local y remota antes de guardar el pin; PairingSessionGate bloquea datos de aplicación y frames binarios antes de paired.
- Android: `FylinkNetworkController` integra listener TLS, anuncios UDP periódicos, lista de dispositivos con expiración, conexión saliente, pairing entrante/saliente y eventos de sesión.
- Windows WPF .NET Framework 4.8: codecs, identidad RSA protegida por DPAPI, SAS, TLS 1.2, discovery UDP y almacenamiento de peers.
- Windows: validación de hello y pair_begin, binding TLS/hello, fingerprint y firma RSA-SHA256.
- Windows: UUID persistente de instalación protegido con DPAPI.
- Windows: PairingApproval y PairingSessionGate equivalentes; el pin solo se persiste tras confirmación local y remota.
- Android y Windows tienen contratos equivalentes para `transfer_offer`, `transfer_decision`, `transfer_ready`, `transfer_finish`, `transfer_result` y `transfer_cancel`, con validación de IDs, nombres seguros, tamaños, SHA-256 y chunk size.
- Android y Windows incorporan un motor de transferencia por streaming: oferta/aceptación, chunks binarios acotados, secuencia/offset contiguos, hash SHA-256, archivo temporal y publicación final solo tras verificación. Android incluye una prueba TLS loopback que envía 700 KB, prueba el selector de destino y verifica un archivo vacío.
- Método de trabajo, cadencia y control de entregables documentados en `WORKING_METHOD.md`.
- CI 50833498495 sobre commit `dad46ef0a23e3bd5559b887f079500a5d894dd9d`: Android analyze, unit tests, APK debug y artifact correctos; build WPF y artifact correctos. Ambos jobs terminaron en success. La primera CI de integración UI (50835772106) encontró errores de ubicación de métodos Flutter y callbacks WPF; se corrigieron. En CI 50836265310, Windows compiló y pasó las pruebas loopback; Android resolvió dependencias y el análisis detectó un único lint de BuildContext tras un await, ya corregido y pendiente de nueva CI.

- Android: Ajustes abre una pantalla con estado, diagnóstico IPv4 y guía de resolución.
- Marca: CI genera launcher icon Android y recurso ICO integrado en el EXE Windows; Android muestra el símbolo de Fylink en la barra superior.
- Conexión: errores salientes Android se etiquetan por etapa TCP/TLS o pairing; Windows aplica timeout de 10 segundos y guía de firewall/aislamiento.
- Figma: la edición quedó bloqueada por el límite de llamadas MCP del plan Starter. No se afirma que las pantallas nuevas se hayan guardado.

## Límites y pendientes
- Los coordinadores de pairing host/joiner implementan el intercambio `hello/pair_begin/pair_confirm/pair_result` sobre TLS en Dart y C#. Android entrega el mismo reader/writer al objeto de sesión después de verificar `pair_result`, sin cancelar la suscripción TCP.
- Los coordinadores están implementados en Dart/C# y la prueba loopback Android ejecuta el intercambio TLS host/joiner con confirmación SAS y apertura de ambos gates.
- La especificación de integración y sus criterios de aceptación están en `PAIRING_SESSION_PROTOCOL.md`.
- La política de pins se aplica desde los coordinadores y los sockets se cierran ante errores de handshake.
- Android: la pantalla ya inicia/detiene la búsqueda, muestra equipos detectados y abre el diálogo SAS antes de emparejar.
- Windows WPF: la pantalla ya inicia/detiene discovery y listener TLS, muestra dispositivos, permite conexión seleccionada o manual por IP/puerto y solicita confirmación SAS mediante diálogo.
- Falta QR en ambas interfaces. La transferencia ya está integrada en el flujo de UI, pero todavía requiere validación cruzada Android↔Windows.
- La prueba loopback automatizada Android↔Android valida el protocolo y TLS en CI; falta la prueba cruzada real Android↔Windows en equipos físicos y automatizarla desde un runner Windows.
- El workflow configura permisos Android de red local en el manifiesto generado para CI; la misma configuración debe conservarse al generar el proyecto Android localmente.
- Windows mantiene la identidad DPAPI bajo propiedad de `App`; el transporte ya no la dispone al detener la escucha, evitando invalidar la identidad global.
- El canal Android ya conserva reader/writer después del pairing y el test loopback verifica un ping/pong posterior al handshake. Windows conserva el stream TLS directamente.
- La UI permite una transferencia por operación y por sesión: se pulsa Enviar o Recibir en ambos extremos; el receptor confirma el archivo y selecciona su carpeta de destino. No se ejecutan transferencias simultáneas en una misma sesión.
- La UI muestra progreso básico. La cancelación cooperativa de una transferencia en curso aún está pendiente.
- La UI WPF y Android permite una sola operación de transferencia por sesión; se envía o recibe un archivo por acción.
- El motor C# tiene prueba loopback automatizada en el runner Windows (700 KB y archivo vacío); falta la prueba cruzada Android↔Windows.
- No se han realizado pruebas cruzadas en dispositivos físicos.
- No entregar builds ni declarar la app lista para probar hasta completar el flujo Android↔Windows.

## Siguiente etapa
1. Implementar el coordinador de pairing de sesión según `PAIRING_SESSION_PROTOCOL.md`, en Dart y C#.
2. Añadir pruebas de integración con sockets/streams loopback para ambos roles y casos de rechazo.
3. Integrar discovery/listener y controles de conexión en Android y Windows.
4. Implementar transferencia de archivos en streaming, verificación SHA-256 y pruebas de protocolo.
