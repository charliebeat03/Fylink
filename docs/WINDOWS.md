# Windows

## Stack propuesto
C# WPF, .NET Framework 4.8 como línea base a validar. Usar .NET Standard 2.0 para componentes compartidos cuando aporte valor.

## Compatibilidad objetivo
Windows 10 versión 1809 o posterior y Windows 11, pendiente de pruebas en instalaciones limpias. La compatibilidad de Fylink no implica que Windows 10 Home/Pro siga recibiendo soporte de seguridad de Microsoft.

## Hotspot
Investigar NetworkOperatorTetheringManager y WinRT interop. Depende de hardware, controladores, perfil y permisos. Mantener fallback manual desde Configuración de Windows.

## UX
Panel lateral de dispositivos/chats, área central de conversación, cola de transferencias, historial, preferencias y diagnóstico.
