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

## Iteración 3 - identidad y pairing base
- Android genera identidad RSA autofirmada y guarda material mediante flutter_secure_storage.
- Windows genera identidad RSA y protege PFX con DPAPI CurrentUser.
- Ambas implementaciones exponen huella SHA-256 y firma RSA-SHA256 del desafío.
- SAS de seis dígitos implementado en Dart y C# con vector común 945779.

## Iteración 4 - transporte TLS
- Añadidas primitivas TCP/TLS en ambas plataformas.

## Iteración 5 - discovery LAN
- Añadido anuncio UDP broadcast FYLINK1 en puerto 43822.
- Los anuncios se tratan como datos no confiables y nunca autentican ni autorizan conexión.

## Iteración 6 - stream TCP
- Añadido lector/escritor Dart que recompone frames fragmentados y conserva frames concatenados.
- Tests de fragmentación y concatenación.

## Iteración 7 - almacenamiento de peers
- Android: PeerPinStore respaldado por flutter_secure_storage.
- Windows: PeerPinStore cifrado con DPAPI CurrentUser.
- Revocación y validación de registros.

## Iteración 8 - primitivas de pairing
- Android y Windows: binding TLS/hello y generación/verificación de pruebas RSA.
- SAS común calculado desde huellas DER y nonce.
- No se guarda confianza antes de confirmación SAS mutua.

## Iteración 9 - hello v1
- Android y Windows: constructor hello con nonce CSPRNG de 32 bytes, certificado DER, huella, capacidades y metadatos.
- Android valida versión, campos, base64, longitud del nonce, huella y coincidencia exacta con el certificado TLS.
- Windows incorpora PeerPinStore y PairingHandshake explícitamente en el proyecto WPF.
- Workflow 48238856181: Android analyze, tests y APK debug correctos; Windows WPF compiló correctamente.

## Iteración 10 - validación criptográfica pair_begin
- Android valida certificado DER X.509, vigencia, algoritmo RSA, tamaño mínimo de 2048 bits y exponente.
- Android comprueba la huella SHA-256 y verifica la firma RSA-SHA256 PKCS#1 sobre el desafío vinculado al nonce y certificado servidor.
- Windows añade validadores de hello y pair_begin, valida binding con TLS, fingerprint y firma RSA.
- Añadidos tests Dart de firma válida, desafío alterado, firma alterada y fingerprint manipulado.
- La validación CI de esta iteración queda pendiente.
