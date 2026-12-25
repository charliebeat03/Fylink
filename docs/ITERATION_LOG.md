# Registro de iteraciones

## Iteración 0 - inicialización
- Repositorio, documentación, roles especializados, marca SVG y workflow de exportación PNG/ICO.
- Workflow 48214275142: éxito; artifact con 16 recursos.

## Iteración 1 - protocolo y seguridad
- Especificación de framing TCP, JSON, chunks, discovery, TLS, firma de desafío, SAS y pinning.
- Vectores byte-exactos compartidos.

## Iteración 2 - esqueletos y codecs
- Apps Android Flutter y Windows WPF, codecs y pruebas iniciales.
- CI para análisis, tests, APK y WPF.

## Iteración 3 - identidad y pairing base
- Identidad RSA autofirmada y persistente en Android y Windows.
- SAS de seis dígitos con vector común 945779.

## Iteraciones 4 a 7 - red y persistencia
- Transporte TLS/TCP, discovery UDP y stream reader/writer.
- PeerPinStore con Flutter Secure Storage y DPAPI.

## Iteración 8 - primitivas de pairing
- Firma de desafío, comparación TLS/hello y SAS común.

## Iteración 9 - hello v1
- Nonce CSPRNG de 32 bytes, certificado DER, huella, capacidades y metadatos.
- CI 48238856181: analyze, tests, APK debug y build WPF correctos.

## Iteración 10 - validación criptográfica pair_begin
- Android valida certificado DER X.509, vigencia, RSA >=2048, fingerprint y firma RSA-SHA256 PKCS#1.
- Windows incorpora validadores de hello y pair_begin con binding TLS, fingerprint y prueba RSA.

## Iteración 11 - aprobación mutua y gate de sesión
- PairingApproval implementado en Dart y C#.
- Persistencia de peer pin condicionada a la confirmación local y remota; rechazo bloquea la sesión.
- PairingSessionGate permite solo mensajes de pairing antes del estado paired.

## Iteración 12 - compatibilidad X.509 y primera revisión CI
- Android actualizado a tbsCertificate.subjectPublicKeyInfo y tbsCertificate.validity para eliminar avisos de API obsoleta.
- Windows compiló correctamente.
- CI 48571051174: Android analyze correcto, 20 tests pasaron y 2 fallaron al verificar firmas RSA; Windows build correcto.

## Iteración 13 - corrección de extracción de clave pública
- Se detectó que la ruta de extracción de modulus/exponent no verificaba las firmas producidas por la identidad local.
- Android decodifica el SubjectPublicKeyInfo DER completo desde el campo hexadecimal publicado por basic_utils y comprueba tamaño y exponente antes de verificar RSA-SHA256/PKCS#1. La primera corrección asumió Base64 por error; el parser fuente confirmó que el campo está codificado en hexadecimal y se ajustó.
- CI 48574673130: analyze, 21 tests, build debug APK y artifact Android correctos; build WPF y artifact Windows correctos. Ambos jobs success.

## Iteración 14 - contrato de pairing de sesión
- Se documentó el orden host/joiner, prueba de posesión mutua, cálculo/confirmación SAS, persistencia de pins y gate de sesión en `PAIRING_SESSION_PROTOCOL.md`.
- Se definieron estados de error, comportamiento ante certificados cambiados, mensajes duplicados/fuera de orden y criterios de integración loopback.
- La especificación no representa implementación ejecutable: el coordinador de sockets sigue pendiente.

## Iteración 15 - identidad de peer y política de cambio de clave
- `pair_begin` exige `deviceId`, `displayName` y `platform` además del certificado, fingerprint y firma. La identidad persistente se separó del fingerprint en la Iteración 16.
- Dart y C# validan el mismo contrato y devuelven los metadatos validados para crear el pin sin valores genéricos.
- Los almacenes de pins permiten buscar por deviceId y rechazar un certificado distinto para un dispositivo ya conocido. La revocación explícita sigue siendo requisito para volver a emparejar una identidad cambiada.
- Se añadieron aserciones Android para los metadatos de pair_begin. CI debe validar la compilación/análisis tras este cambio.

## Iteración 16 - siguiente
- Conectar estas primitivas a sockets TLS mediante coordinadores de sesión y pruebas loopback de host/joiner.
- Añadir pruebas equivalentes en Windows y cerrar el gate de datos hasta resultado mutuo.


## Iteración 16 - identidad estable de instalación
- Se corrigió un defecto de diseño: derivar `deviceId` del fingerprint impedía reconocer una misma instalación después de rotar su certificado.
- Android persiste un UUID de instalación en Flutter Secure Storage; las instalaciones existentes reciben uno durante la migración sin regenerar el certificado.
- Windows persiste un UUID independiente protegido con DPAPI.
- `hello` y `pair_begin` separan el UUID estable del fingerprint criptográfico. Las validaciones comprueban el UUID y calculan el fingerprint desde el certificado.
- Se añadió una prueba Android de independencia entre deviceId y fingerprint.
- El coordinador TLS permanece pendiente.


## Iteración 18 - coordinador de pairing de sesión
- Android incorpora `PairingSessionCoordinator` con roles host/joiner sobre `SecureSocket`: hello, pair_begin bilateral, SAS, confirmación bilateral, persistencia del pin, pair_result y apertura del gate.
- Windows incorpora el coordinador equivalente sobre un `Stream` TLS, con los mismos mensajes, orden y validaciones.
- El joiner comprueba que el certificado TLS, el hello y el pair_begin del host corresponden a la misma identidad. Ambos lados rechazan frames binarios antes del pairing y cierran el transporte ante errores.
- La aprobación de usuario se inyecta como callback para mantener la lógica de red separada de la UI.
- La primera ejecución CI 48582957055 confirmó build WPF correcto, pero el análisis Dart detectó tres detalles de estilo y un acceso nullable en el coordinador. Se corrigieron antes de dar por cerrada la iteración.
- Pendiente: conectar callbacks a diálogos reales, ejecutar pruebas loopback automatizadas para ambos roles y conectar el coordinador al ciclo de vida de discovery/listener. La implementación no se declara probada en red física.

- La segunda ejecución de CI (48583797757) confirmó build Windows correcto y señaló únicamente dos reglas de estilo Dart en el parser de discovery. Se añadieron bloques explícitos; se vuelve a ejecutar CI antes de cerrar el lote.


## Iteración 19 - verificación loopback y endurecimiento del coordinador
- Se añadió una prueba de integración Dart que crea un servidor TLS loopback y conecta host/joiner mediante certificados efímeros; verifica que ambos extremos muestran el mismo SAS, guardan un pin y abren el gate solo después de la aprobación mutua.
- Se corrigió una condición redundante en el joiner Dart.
- Se corrigió el flujo de rechazo del host Windows: una denegación local ya no provoca una segunda confirmación remota sobre una aprobación ya rechazada.
- Windows ahora aplica timeout al callback de consentimiento además del timeout de lectura de mensajes; la sesión falla cerrando el stream si la UI no responde.
- CI anterior 48584120661 terminó success en Android y Windows. La nueva prueba se validará en la siguiente ejecución, no se da por pasada antes del resultado.


## Iteración 20 - red local Android y pairing desde la interfaz
- Se incorporó `FylinkNetworkController`: inicia listener TLS y discovery UDP, anuncia cada dos segundos, mantiene la lista de dispositivos cercanos con expiración, acepta conexiones entrantes y permite conectar a dispositivos detectados.
- La confianza se delega al coordinador de pairing; los anuncios UDP nunca autorizan una conexión. TLS acepta provisionalmente el certificado autofirmado y el coordinador verifica la coincidencia con hello y la prueba RSA antes de solicitar aprobación.
- La pantalla Android inicia/detiene la búsqueda, muestra equipos detectados y dirección, conecta al seleccionado y presenta el SAS de seis dígitos con opciones explícitas de aceptar/rechazar. La sesión segura se mantiene, pero todavía no transfiere archivos.
- El workflow añade permisos INTERNET, estado de red, Wi-Fi y multicast al manifiesto Android generado durante CI, y desactiva tráfico HTTP sin cifrar.
- La integración Windows en su interfaz, el fallback IP/QR y las pruebas en hardware permanecen pendientes.


## Iteración 21 - conectividad Windows desde WPF
- La interfaz Windows dejó de ser un mockup: puede iniciar/detener el listener TLS y discovery UDP, anunciarse en LAN, recibir anuncios de Android/Windows y mantener una lista de equipos recientes.
- Se añadió conexión saliente al dispositivo seleccionado y fallback manual por host/IP + puerto. Tanto conexiones entrantes como salientes ejecutan el coordinador bilateral y muestran el SAS en un diálogo de confirmación explícita.
- Las sesiones emparejadas se mantienen abiertas y se reflejan en el estado de la interfaz; el gate todavía no transporta archivos porque el motor de transferencia no está implementado.
- Se corrigió la propiedad de la identidad Windows: detener el transporte ya no elimina el certificado que pertenece a la aplicación.
- Pendiente: QR, expiración/gestión visual de sesiones, transferencia binaria y pruebas cruzadas Android↔Windows en equipos reales.

## Iteración 22 - contratos de transferencia y validación de metadatos
- Se añadieron contratos equivalentes Dart/C# para oferta, decisión, preparación, finalización, resultado y cancelación de transferencias.
- Se validan UUID canónicos, nombres de archivo sin rutas ni caracteres de control, límite UTF-8 de 255 bytes, tamaño no negativo, SHA-256 hexadecimal, MIME acotado y chunks de hasta 256 KiB.
- Android incorpora pruebas unitarias de round-trip, correspondencia de transferId y rechazo de metadatos inválidos.
- Windows incluye el nuevo contrato en el proyecto WPF. La compilación CI verificará la integración.
- No se declara transferencia implementada: todavía faltan el motor streaming y la continuidad del canal después del pairing.

## Iteración 23 - continuidad del canal después del pairing
- Se corrigió un defecto de ciclo de vida: Android cerraba el FylinkFrameStreamReader al terminar el handshake, lo que impedía usar con seguridad el mismo socket para la transferencia.
- PairingSessionCoordinator ahora puede entregar el gate, reader y writer al propietario de la sesión una vez recibido el pair_result remoto.
- FylinkPairedSession conserva los objetos de lectura/escritura y los cierra al cerrar la sesión; no se crea una segunda suscripción al stream TCP.
- La prueba TLS loopback amplía la negociación: después de emparejar, intercambia ping/pong por el canal retenido.
- Windows ya opera directamente sobre el stream TLS y no necesitó una segunda suscripción.
- El CI debe confirmar analyze, tests y build de ambas plataformas antes de cerrar esta iteración.
## Iteración 24 - motor de transferencia streaming
- Android incorpora FylinkTransferSession para enviar y recibir archivos mediante el canal TLS retenido por FylinkPairedSession.
- Windows incorpora FylinkTransferSession equivalente sobre el stream TLS y queda incluido explícitamente en el proyecto WPF.
- El emisor calcula SHA-256 en una lectura previa y transmite el archivo en bloques de hasta 256 KiB, sin cargarlo completo en memoria.
- El receptor valida transferId, secuencia, offset, tamaño ofertado y hash; escribe en un temporal del directorio destino y solo publica el archivo después de verificar el contenido.
- Los nombres duplicados reciben sufijo incremental y no se sobrescribe un archivo existente.
- La prueba Android TLS loopback amplía el ping/pong posterior al pairing con una transferencia real de archivo de 700 KB y comparación byte a byte.
- La primera CI para el commit d1a6405c confirmó el build WPF, pero el análisis Dart detectó tres accesos nullable al archivo temporal y dos aserciones `!` innecesarias en la prueba. Se corrigieron usando una referencia local no nullable para el archivo abierto y limpiando las aserciones.
- La corrección requiere una nueva CI antes de cerrar la iteración.
- Pendiente: conectar los motores a los selectores/diálogos de ambas interfaces y probar la interoperabilidad Android↔Windows.
## Iteración 25 - integración de transferencia en Android
- La pantalla Android conserva las sesiones emparejadas y ofrece acciones Enviar y Recibir por sesión.
- Enviar abre el selector nativo de archivos; recibir solicita consentimiento mostrando nombre, tamaño y MIME, y permite elegir carpeta mediante el selector de directorios del sistema.
- Se muestra estado y progreso de transferencia. Se limita el flujo de UI a una operación por sesión y un archivo por acción para evitar lecturas concurrentes sobre el mismo stream.
- La conexión manual por IP/puerto quedó habilitada en Android.
- Se añadió `file_picker` como dependencia para usar los selectores del sistema sin pedir permisos amplios de almacenamiento.

## Iteración 26 - integración de transferencia en Windows y pruebas adicionales
- WPF muestra sesiones emparejadas y botones Enviar archivos/Recibir archivo.
- Enviar abre OpenFileDialog; recibir solicita confirmación y permite escoger carpeta mediante FolderBrowserDialog.
- Se añadió progreso y estado de transferencia; los controles se bloquean mientras una operación está activa.
- El motor Windows recibe un selector de destino explícito para guardar el archivo en la carpeta elegida.
- La prueba TLS loopback Android se amplió para verificar el callback de selección de destino y una transferencia de archivo vacío después de una transferencia de 700 KB, comprobando que la misma sesión permanece sincronizada.
- La prueba cruzada Android↔Windows, cancelación y pruebas físicas continúan pendientes.
## Iteración 27 - correcciones de integración y cobertura Windows
- La primera CI de la integración UI (50835772106) encontró que los helpers Flutter se habían insertado en el widget raíz en vez de en el estado de la pantalla. Se trasladaron a `_DevicesPageState`.
- La misma CI encontró dos callbacks de progreso WPF cuyo lambda devolvía una propiedad Task en un delegado Action. Se corrigieron para despachar la actualización visual sin devolver un valor.
- Se añadió `apps/windows.tests`, un ejecutable de integración .NET Framework 4.8 que crea un TCP loopback y prueba transferencia de 700 KB, comparación byte a byte y archivo vacío en la misma sesión.
- El workflow de Windows ahora compila y ejecuta el test de transferencia después de compilar WPF.
- El resultado de la nueva CI queda pendiente; no se considera cerrado hasta que Android y Windows terminen correctamente.
## Iteración 28 - endurecimiento del ciclo de vida UI y guía de uso
- El análisis Flutter de CI 50836265310 detectó un único lint: se consultaba ScaffoldMessenger usando BuildContext después del selector de archivos. Se añadió comprobación de `mounted` inmediatamente después del await.
- Windows compiló WPF, compiló el proyecto de pruebas y ejecutó correctamente las transferencias loopback de 700 KB y archivo vacío.
- Se redactó `QUICK_START.md` con la conexión, comparación SAS, envío/recepción, conexión manual y límites reales del MVP.
- La nueva ejecución CI debe confirmar que Android analyze, tests y APK terminan correctamente.

## Iteración 31 - compileSdk homogéneo en módulos Android
- CI 50839237218 confirmó que fijar `:app` en compileSdk 36 no basta: el módulo Gradle `:file_picker` mantiene compileSdk 34 y su metadata rechaza `flutter_plugin_android_lifecycle 2.0.35`, que requiere API 36.
- El workflow añade una sobreescritura Gradle posterior a la evaluación de cada subproyecto Android, fijando compileSdk 36 también en los módulos de plugins. Se mantiene minSdk 26 y targetSdk independiente.
- Esta corrección se valida en la siguiente CI antes de considerar generado el APK.


## Iteración 32 - artefactos de distribución MVP
- CI 50841897393 completó con éxito ambos jobs: Windows Release + tests loopback; Android API 36 + analyze + 28 tests + APK debug.
- Se descargaron e inspeccionaron los artefactos. El APK debug resultó demasiado grande para una distribución práctica (aprox. 152 MB).
- El workflow pasa a generar APK Android Release. Windows se empaqueta como ZIP con `Fylink.exe` y un LEEME con requisitos (.NET Framework 4.8) y pasos de ejecución.
- La transferencia física Android↔Windows sigue siendo una validación manual pendiente; no se declara MVP plenamente validado hasta completar el checklist.


## Iteración 33 - diagnóstico, ajustes y marca integrada
- Se encontró el botón Ajustes Android con callback vacío. Ahora abre una pantalla con estado de red, diagnóstico de interfaces IPv4 y guía de resolución.
- Los errores de conexión Android se etiquetan por etapa TCP/TLS o pairing y la interfaz conserva el detalle técnico.
- Windows añade timeout de 10 segundos al establecimiento TCP/TLS y timeout de 15 segundos en handshake entrante, con mensajes de diagnóstico para firewall, TLS, timeout y aislamiento de red.
- CI genera PNG/ICO desde SVG, configura launcher icon adaptativo Android y embebe el ICO en el EXE WPF.
- Se refina el tema WPF con botones redondeados y Android con tarjetas de borde translúcido.
- Figma no pudo guardarse: el plan Starter alcanzó el límite de llamadas MCP. Las pantallas antiguas siguen siendo el estado real del archivo.
- El chat sigue pendiente de implementación real; la interoperabilidad física Android↔Windows no está validada.


## Iteración 34 - contrato de chat local
- Se especifica el chat privado por dispositivo en docs/CHAT_PROTOCOL.md: mensajes de texto, acuses, límites, estados de entrega, deduplicación y adjuntos como transferencias existentes.
- Se fija como requisito un router único por sesión: ningún chat ni transferencia puede abrir un segundo lector sobre el mismo socket TLS.
- Esto es especificación, no una función implementada. La UI de chat y el transporte multiplexado siguen pendientes.


## Iteración 35 - diagnóstico persistente de conexión
- La APK Release v3 se generó correctamente desde el commit 48851a00d34e5cb8ec234f4f7ecc3f8748d4f530; tamaño del APK 53.633.692 bytes. SHA-256 registrado en la entrega de artefactos.
- Android ahora muestra un diálogo persistente de diagnóstico al fallar una conexión, identifica etapa TCP/TLS o emparejamiento y permite copiar el detalle técnico completo.
- Windows identifica explícitamente si el fallo ocurrió durante TCP/TLS o durante el emparejamiento.
- La herramienta Figma rechazó una nueva llamada por límite de MCP del plan Starter. No se hicieron cambios al documento Figma en esta iteración.
- Sigue sin existir una prueba física Android↔Windows. La causa original no puede declararse corregida hasta capturar el error exacto y completar esa prueba.
