# Framing y serialización v1

## JSON de control
UTF-8 estricto, sin BOM. Cada objeto se serializa como JSON compacto. Los nombres de propiedades son sensibles a mayúsculas y minúsculas.

Ejemplo:
{
  "v": 1,
  "type": "ping",
  "id": "d1a4c7a2-2b1d-4f63-a55c-7d9f4d2a1001",
  "body": {"sentAt": "2026-12-09T00:00:00Z"}
}

El framing TCP antepone cuatro bytes big-endian con el tamaño de los bytes siguientes. El byte siguiente al prefijo es 0x01, seguido del JSON UTF-8.

## Lectura
Implementar una operación equivalente a ReadExactlyAsync: continuar leyendo hasta completar los cuatro bytes de longitud y luego el frame entero. EOF antes de completar equivale a desconexión.

## Escritura
Serializar a UTF-8, validar longitud, construir prefijo y tipo, y escribir el frame completo bajo un único lock por stream. Evitar que dos tareas intercalen bytes.

## Binario
Frame 0x02: UUID de 16 bytes, sequence uint32, offset uint64 y datos. Enteros big-endian. Los datos se transmiten por chunks, nunca se acumula el archivo entero.

## UUID
JSON usa texto canónico minúsculo con guiones. En binario, los 16 bytes siguen el orden de red RFC 4122. No usar directamente el orden mixto histórico de Guid.ToByteArray() de .NET; normalizarlo explícitamente.
