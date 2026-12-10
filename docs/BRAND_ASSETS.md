# Recursos de marca y exportación

## Maestros
Los SVG maestros están en `assets/brand/`. El símbolo es vectorial y se puede usar en tamaños grandes o pequeños sin pixelación.

## Exportaciones
Ejecutar desde la raíz:
```bash
python -m pip install cairosvg pillow
python tools/generate-brand-assets.py
```

El script crea `assets/brand/generated/` con PNGs de varios tamaños, icono de Windows ICO multirresolución y símbolo transparente. Los resultados generados están ignorados por Git para evitar duplicar binarios; GitHub Actions los publica como artifact descargable.

## Android
- Usar el PNG 512 como fuente de launcher para el generador de iconos del proyecto Flutter.
- Preparar foreground y background adaptativos como recursos separados cuando se cree la app Android.
- Validar recorte circular, squircle y máscaras de fabricantes.
- No colocar texto pequeño dentro del launcher icon.

## Windows
- Usar `fylink.ico` en el ejecutable, instalador y accesos directos.
- Mantener PNG 256 y 512 para superficies que no admitan ICO.

## Iconos dentro de la app
Los iconos de interfaz deben mantener grosor de trazo, esquinas y proporciones consistentes. Preferir SVG en el repositorio y exportación raster solo en los puntos de integración que la plataforma requiera.

## Estado
La primera propuesta de símbolo está en revisión. Las exportaciones no se consideran aprobadas hasta comprobarlas en Android y Windows reales.
