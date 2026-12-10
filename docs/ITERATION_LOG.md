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
- Tests Android para firma válida, nonce alterado, firma alterada y fingerprint manipulado.

## Iteración 11 - aprobación mutua y gate de sesión
- PairingApproval implementado en Dart y C#.
- Persistencia de peer pin condicionada a la confirmación local y remota; rechazo bloquea la sesión.
- PairingSessionGate permite solo mensajes de pairing antes del estado paired y bloquea frames binarios y datos de aplicación.
- Tests Dart para aprobación unilateral, aprobación mutua, rechazo y fallo de persistencia.

## Iteración 12 - compatibilidad X.509 y revisión CI
- Android actualizado a tbsCertificate.subjectPublicKeyInfo y tbsCertificate.validity para eliminar avisos de API obsoleta.
- Windows ya compiló correctamente con PairingApproval.
- Nueva ejecución CI pendiente para verificar conjuntamente iteraciones 10, 11 y 12.
