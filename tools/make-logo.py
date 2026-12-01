# Genera el logo del addon (ForeverHeal/Media/logo.tga): una rueda en miniatura con seis porciones
# en los colores de las tres ruedas (curas verde, CDs naranja, bufos azul; = TINTS en Wheel.lua)
# sobre un disco oscuro. Va en el botón del minimapa y como IconTexture del .toc.
# Con --curseforge saca además docs/img/logo-400.png (logo cuadrado de la ficha de CurseForge),
# dibujado a 400 px (no reescalado del de 64) y sin tocar el .tga.
# Uso: python tools/make-logo.py [--curseforge]
import math
import os
import sys
from PIL import Image, ImageDraw

SIZE = 64
SS = 8
OUT = os.path.join(os.path.dirname(__file__), "..", "ForeverHeal", "Media", "logo.tga")

GREEN = (77, 217, 102)
ORANGE = (255, 153, 51)
BLUE = (89, 166, 255)
# De arriba y siguiendo el reloj: tres curas, un CD, dos bufos (la de curas es la que más se usa).
SLICES = [GREEN, GREEN, ORANGE, BLUE, BLUE, GREEN]

def draw(size):
    big = size * SS
    c = big / 2
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    R_BG = 31.5 * SS * size / 64     # disco de fondo
    R_OUT = 28.5 * SS * size / 64    # borde de fuera de las porciones
    R_IN = 10.5 * SS * size / 64     # hueco central
    R_DOT = 7 * SS * size / 64       # punto del centro
    GAP = 4              # grados de separación entre porciones

    d.ellipse([c - R_BG, c - R_BG, c + R_BG, c + R_BG], fill=(20, 24, 30, 255))
    n = len(SLICES)
    step = 360 / n
    for i, col in enumerate(SLICES):
        # PIL mide los ángulos desde las 3 en punto y en sentido del reloj; la 1 centrada arriba.
        mid = -90 + i * step
        d.pieslice([c - R_OUT, c - R_OUT, c + R_OUT, c + R_OUT],
                   mid - step / 2 + GAP / 2, mid + step / 2 - GAP / 2, fill=col + (255,))
    d.ellipse([c - R_IN, c - R_IN, c + R_IN, c + R_IN], fill=(20, 24, 30, 255))
    d.ellipse([c - R_DOT, c - R_DOT, c + R_DOT, c + R_DOT], fill=(240, 240, 240, 255))

    return img.resize((size, size), Image.LANCZOS)


draw(SIZE).save(OUT)
print("ok", OUT)
if "--curseforge" in sys.argv:
    cf = os.path.join(os.path.dirname(__file__), "..", "docs", "img", "logo-400.png")
    draw(400).save(cf)
    print("ok", cf)
