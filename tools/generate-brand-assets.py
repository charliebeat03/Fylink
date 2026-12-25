#!/usr/bin/env python3
"""Generate PNG and ICO exports from Fylink's SVG master assets.

Requires: Python 3.10+, cairosvg, Pillow
Install: python -m pip install cairosvg pillow
Run from repository root: python tools/generate-brand-assets.py
"""
from pathlib import Path
import io
import cairosvg
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BRAND = ROOT / "assets" / "brand"
OUT = BRAND / "generated"
OUT.mkdir(parents=True, exist_ok=True)

def render(svg_name: str, size: int) -> Image.Image:
    data = cairosvg.svg2png(url=str(BRAND / svg_name), output_width=size, output_height=size)
    return Image.open(io.BytesIO(data)).convert("RGBA")

# General app icon exports.
for size in (1024, 512, 256, 192, 144, 96, 72, 48, 32):
    render("fylink-app-icon.svg", size).save(OUT / f"fylink-{size}.png", optimize=True)

# Windows ICO contains multiple resolutions.
ico_image = render("fylink-app-icon.svg", 256)
ico_image.save(OUT / "fylink.ico", format="ICO",
               sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])

# Transparent symbol for in-app surfaces and adaptive launcher foreground.
for size in (512, 256, 128, 64, 32, 24):
    render("fylink-symbol.svg", size).save(OUT / f"fylink-symbol-{size}.png", optimize=True)

print(f"Generated brand exports in: {OUT}")
