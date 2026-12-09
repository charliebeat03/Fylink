# Registro de iteraciones

## Iteración 0 - inicialización
- Repositorio y rama foundation/initial-spec.
- Documentación de producto, requisitos, arquitectura, plataformas, UI/UX, pruebas y releases.
- Diez perfiles de agentes especializados.
- Primera propuesta de marca SVG y seis iconos.
- Script y workflow de exportación PNG/ICO.
- Workflow 48214275142: éxito; artifact verificado con 16 recursos.

## Iteración 1 - protocolo y seguridad
- Especificación de framing TCP, mensajes JSON, chunks binarios y discovery.
- Política de TLS 1.2 mínimo, identidad autofirmada, firma de desafío, SAS y pinning.
- Vectores byte-exactos JSON, binario y SAS.
- Se documentó que el diseño no sustituye pruebas criptográficas ni auditoría.

## Iteración 2 - esqueletos y codecs
- App Android Flutter con pantalla inicial y codec de framing.
- App Windows WPF .NET Framework 4.8 con pantalla inicial y codec.
- Tests Dart de JSON, binario y entradas inválidas.
- CI para analyze/tests/APK y build WPF.
- Se detectaron y corrigieron dependencias Android incompatibles y una inclusión de fuente faltante en el proyecto WPF; la validación de la revisión actual está en curso.

## Iteración 3 - identidad y pairing base
- Android genera identidad RSA autofirmada y guarda material mediante flutter_secure_storage.
- Windows genera identidad RSA y protege PFX con DPAPI CurrentUser.
- Ambas implementaciones exponen huella SHA-256 y firma RSA-SHA256 del desafío.
- SAS de seis dígitos implementado en Dart y C# con vector común 945779.
- Parser Dart valida frames JSON y binarios completos; C# ya codifica chunks binarios.
- No hay todavía sockets TLS, discovery ni transferencias reales.


## Iteración 4: transporte TLS inicial
- CI anterior confirmado verde en Android y Windows (workflow 48219332938).
- Añadida primitiva TCP/TLS para Android con listener y conexión saliente.
- Añadida primitiva TCP/TLS 1.2 para Windows con listener y conexión saliente.
- La validación de certificados se mantiene explícita y delegada al emparejamiento; no se habilita confianza automática.
- La capa aún no implementa discovery, pins persistentes, handshake de aplicación ni transferencias.
- Próximo paso: validar compilación y añadir pruebas de transporte/flujo de emparejamiento.


## Iteración 5: descubrimiento LAN
- Añadido anuncio UDP broadcast FYLINK1 en puerto 43822 para Android y Windows.
- Los anuncios incluyen identificador, nombre visible, plataforma, puerto TCP, rango de protocolo y nonce efímero; límite de 1200 bytes.
- Los paquetes se tratan como datos no confiables y nunca autentican ni autorizan conexión.
- Añadidos tests Dart de construcción y rechazo de paquetes inválidos.
- Integrado el archivo de discovery en el proyecto WPF.
- Próximo paso: integrar discovery en la interfaz y desarrollar pairing con verificación de certificado y SAS.


## Iteración 6: lectura robusta del stream TCP
- Añadido lector Dart que recompone frames aunque TCP entregue el prefijo y el payload en fragmentos separados.
- El lector conserva bytes sobrantes cuando llegan varios frames en un mismo bloque y valida cada frame antes de entregarlo.
- Añadido escritor de frames JSON/binarios sobre StreamSink.
- Añadidas pruebas para fragmentación arbitraria y frames concatenados.
- CI 48222307137 confirmado verde para Android (analyze, tests, APK debug) y Windows (build WPF).
- Pendiente: implementar la misma cobertura de stream en Windows ya existente y conectar el handshake/pairing real.


## Iteración 7: almacenamiento local de peers autorizados
- Android: añadido PeerPinStore respaldado por flutter_secure_storage; valida formato de huella SHA-256, metadatos mínimos y fecha, y ofrece listado, alta aprobada y revocación.
- Windows: añadido PeerPinStore con cifrado DPAPI CurrentUser y escritura mediante archivo temporal/reemplazo; valida los registros y ofrece listado, alta aprobada y revocación.
- Añadidos tests unitarios Dart para aceptar registros válidos y rechazar huellas, plataformas e identificadores inválidos.
- El almacenamiento todavía no se invoca desde una sesión real: no confiar en un peer ni guardar su pin hasta completar el handshake y confirmar el mismo SAS en ambos extremos.
- Siguiente paso: handshake autenticado multiplataforma, verificación de firma y pinning conectado a TLS.


## Iteración 8: primitivas de handshake v1
- Android: añadido PairingHandshake para validar coincidencia byte a byte entre certificado DER observado en TLS y certificado anunciado en hello, generar pair_begin con certificado DER y prueba de posesión firmada, comprobar pins conocidos y calcular SAS a partir de certificados DER.
- Windows: añadido PairingHandshake para construir el desafío FYLINK-PAIR-V1, comparar certificado TLS/hello en tiempo constante respecto al contenido y verificar firma RSA-SHA256 PKCS#1 del cliente, incluyendo vigencia del certificado y clave RSA mínima de 2048 bits.
- Añadidos tests Dart para disposición exacta del desafío y rechazo de sustitución de certificado.
- Estas son primitivas verificables, aún no un flujo de sesión integrado. No se permite marcar un peer como confiable ni enviar datos hasta completar confirmación SAS mutua y enlazar callbacks de validación TLS con pins.
